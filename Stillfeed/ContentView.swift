import SwiftUI
import WebKit

struct ContentView: View {
    @EnvironmentObject private var instagram: InstagramWebController
    @EnvironmentObject private var usage: UsageTracker
    @Environment(\.scenePhase) private var scenePhase
    @State private var showSettings = false

    var body: some View {
        VStack(spacing: 0) {
            topBar
            WebViewHost(webView: instagram.webView)
                .ignoresSafeArea(edges: .bottom)
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .onAppear {
            instagram.onPostSeen = { [weak tracker = usage] in tracker?.countPost() }
            usage.resume()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { usage.resume() } else { usage.pause() }
        }
    }

    private var topBar: some View {
        HStack(spacing: 16) {
            Button {
                instagram.goBack()
            } label: {
                Image(systemName: "chevron.left")
            }
            .disabled(!instagram.canGoBack)
            .accessibilityLabel("Zurück")

            Spacer()

            Label(usage.label, systemImage: "timer")
                .font(.footnote.monospacedDigit())
                .foregroundStyle(.secondary)
                .accessibilityLabel("Heute \(usage.label)")

            Spacer()

            Button {
                showSettings = true
            } label: {
                Image(systemName: "slider.horizontal.3")
            }
            .accessibilityLabel("Einstellungen")
        }
        .font(.body.weight(.medium))
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .overlay(alignment: .bottom) {
            if instagram.isLoading {
                ProgressView().progressViewStyle(.linear).tint(.accentColor)
            }
        }
    }
}

/// Puts the one long-lived web view on screen without ever recreating it.
struct WebViewHost: UIViewRepresentable {
    let webView: WKWebView
    func makeUIView(context: Context) -> WKWebView { webView }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
