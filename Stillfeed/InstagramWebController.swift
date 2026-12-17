import SwiftUI
import WebKit

/// Owns the one Instagram web view. It lives as long as the app, so switching
/// screens or opening the settings never reloads Instagram.
@MainActor
final class InstagramWebController: NSObject, ObservableObject {
    let webView: WKWebView
    @Published private(set) var isLoading = true
    @Published private(set) var canGoBack = false

    /// Called for every post that was on screen long enough to be seen.
    var onPostSeen: (@MainActor () -> Void)?

    private let settings: InstagramSettings
    private let contentController = WKUserContentController()
    private var observations: [NSKeyValueObservation] = []

    init(settings: InstagramSettings) {
        self.settings = settings

        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()            // keeps the sign-in between launches
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = .all   // no autoplay
        config.applicationNameForUserAgent = "Version/18.0 Mobile/15E148 Safari/604.1"
        config.userContentController = contentController

        webView = WKWebView(frame: .zero, configuration: config)
        webView.allowsBackForwardNavigationGestures = true
        webView.isInspectable = true
        webView.scrollView.contentInsetAdjustmentBehavior = .never

        super.init()

        contentController.add(MessageProxy(self), name: "stillfeed")
        installScripts()
        webView.navigationDelegate = self
        webView.uiDelegate = self

        let refresh = UIRefreshControl()
        refresh.addTarget(self, action: #selector(pullToRefresh(_:)), for: .valueChanged)
        webView.scrollView.refreshControl = refresh

        observations = [
            webView.observe(\.isLoading, options: [.new]) { [weak self] view, _ in
                Task { @MainActor in self?.isLoading = view.isLoading }
            },
            webView.observe(\.canGoBack, options: [.new]) { [weak self] view, _ in
                Task { @MainActor in self?.canGoBack = view.canGoBack }
            },
        ]

        settings.onChange = { [weak self] in self?.settingsChanged() }
        webView.load(URLRequest(url: InstagramRules.startURL(settings)))
    }

    func reload() { webView.reload() }

    func goBack() { if webView.canGoBack { webView.goBack() } }

    func goHome() { webView.load(URLRequest(url: InstagramRules.startURL(settings))) }

    /// Removes Instagram's cookies and stored data from this app (signs out).
    func signOut() async {
        let store = WKWebsiteDataStore.default()
        let records = await store.dataRecords(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes())
        let instagram = records.filter { $0.displayName.contains("instagram") || $0.displayName.contains("facebook") }
        await store.removeData(ofTypes: WKWebsiteDataStore.allWebsiteDataTypes(), for: instagram)
        goHome()
    }

    private func installScripts() {
        contentController.removeAllUserScripts()
        contentController.addUserScript(WKUserScript(
            source: InstagramScripts.early(settingsJSON: settings.json),
            injectionTime: .atDocumentStart,
            forMainFrameOnly: true))
        contentController.addUserScript(WKUserScript(
            source: InstagramScripts.main,
            injectionTime: .atDocumentEnd,
            forMainFrameOnly: true))
    }

    private func settingsChanged() {
        // Next page loads get the new settings, and the open page switches now.
        installScripts()
        webView.evaluateJavaScript("window.__stillfeedApply && window.__stillfeedApply(\(settings.json));")
        if settings.dmsOnly, let url = webView.url, InstagramRules.redirect(for: url, settings: settings) != nil {
            goHome()
        }
    }

    @objc private func pullToRefresh(_ control: UIRefreshControl) {
        webView.reload()
        control.endRefreshing()
    }

    fileprivate func received(_ body: Any) {
        guard let message = body as? [String: Any], let type = message["type"] as? String else { return }
        if type == "post" { onPostSeen?() }
    }
}

// MARK: - Navigation

extension InstagramWebController: WKNavigationDelegate, WKUIDelegate {
    func webView(_ webView: WKWebView,
                 decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else { return decisionHandler(.allow) }
        let isMainFrame = navigationAction.targetFrame?.isMainFrame ?? true

        // Links away from Instagram open in Safari, so this view stays on Instagram.
        if isMainFrame, !InstagramRules.isInstagram(url), !InstagramRules.isSignInHelper(url),
           url.scheme == "http" || url.scheme == "https" {
            if navigationAction.navigationType == .linkActivated || navigationAction.targetFrame == nil {
                UIApplication.shared.open(InstagramWebController.unwrapRedirect(url))
                return decisionHandler(.cancel)
            }
        }
        // Instagram's "open in app" links: stay here.
        if let scheme = url.scheme, scheme != "http", scheme != "https", scheme != "about", scheme != "blob", scheme != "data" {
            return decisionHandler(.cancel)
        }
        if isMainFrame, let target = InstagramRules.redirect(for: url, settings: settings) {
            decisionHandler(.cancel)
            webView.load(URLRequest(url: target))
            return
        }
        decisionHandler(.allow)
    }

    /// Links that open a new window load in this view instead.
    func webView(_ webView: WKWebView,
                 createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction,
                 windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = navigationAction.request.url {
            if InstagramRules.isInstagram(url) {
                webView.load(URLRequest(url: url))
            } else {
                UIApplication.shared.open(InstagramWebController.unwrapRedirect(url))
            }
        }
        return nil
    }

    /// Instagram wraps outside links in l.instagram.com/?u=…; open the real address.
    static func unwrapRedirect(_ url: URL) -> URL {
        guard url.host?.hasPrefix("l.instagram.com") == true || url.host?.hasPrefix("l.facebook.com") == true,
              let target = URLComponents(url: url, resolvingAgainstBaseURL: false)?
                .queryItems?.first(where: { $0.name == "u" })?.value,
              let real = URL(string: target) else { return url }
        return real
    }
}

/// Keeps the message handler from holding the controller forever.
private final class MessageProxy: NSObject, WKScriptMessageHandler {
    weak var owner: InstagramWebController?
    init(_ owner: InstagramWebController) { self.owner = owner }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        let body = message.body
        MainActor.assumeIsolated { owner?.received(body) }
    }
}
