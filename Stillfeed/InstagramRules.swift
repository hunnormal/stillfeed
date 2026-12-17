import Foundation

/// Where a page of instagram.com may go. The same rules run in the page
/// (InstagramScripts.main) for changes Instagram makes without a full load.
enum InstagramRules {
    static let home = URL(string: "https://www.instagram.com/")!
    static let followingHome = URL(string: "https://www.instagram.com/?variant=following")!
    static let inbox = URL(string: "https://www.instagram.com/direct/inbox/")!

    /// Paths that must stay reachable in "messages only" mode (sign-in, checks).
    static let dmsOnlyAllowed = ["/direct/", "/accounts/", "/challenge/", "/two_factor", "/auth_platform/", "/privacy/checks/", "/consent/"]

    static func isInstagram(_ url: URL) -> Bool {
        guard let host = url.host?.lowercased() else { return false }
        return host == "instagram.com" || host.hasSuffix(".instagram.com")
    }

    /// Hosts Instagram's own sign-in may pass through.
    static func isSignInHelper(_ url: URL) -> Bool {
        guard let host = url.host?.lowercased() else { return false }
        return host.hasSuffix("facebook.com") || host.hasSuffix("fbcdn.net") || host.hasSuffix("cdninstagram.com") || host.hasSuffix("meta.com")
    }

    static func startURL(_ settings: InstagramSettings) -> URL {
        if settings.dmsOnly { return inbox }
        return settings.followingFeed ? followingHome : home
    }

    /// The address to go to instead, or nil to allow `url`.
    static func redirect(for url: URL, settings: InstagramSettings) -> URL? {
        guard isInstagram(url) else { return nil }
        let path = url.path.isEmpty ? "/" : (url.path.hasSuffix("/") ? url.path : url.path + "/")
        let query = url.query ?? ""

        if settings.dmsOnly, !dmsOnlyAllowed.contains(where: { path.hasPrefix($0) }) {
            return inbox
        }
        // The Reels feed, and a profile's Reels tab.
        if path == "/reels/" { return startURL(settings) }
        let parts = path.split(separator: "/")
        if parts.count == 2, parts[1] == "reels" {
            return URL(string: "https://www.instagram.com/\(parts[0])/")
        }
        // Explore pages other than search become the plain search page.
        // "/explore/" itself stays: the page script hides its grid, which is faster than a reload.
        if path != "/explore/", path.hasPrefix("/explore/"), !path.hasPrefix("/explore/search/"), !path.hasPrefix("/explore/tags/"), !path.hasPrefix("/explore/locations/") {
            return URL(string: "https://www.instagram.com/explore/search/")
        }
        if settings.hideComments, path.hasSuffix("/comments/") {
            return URL(string: "https://www.instagram.com" + path.dropLast("comments/".count))
        }
        if settings.followingFeed, path == "/", !query.contains("variant=following") {
            return followingHome
        }
        return nil
    }
}
