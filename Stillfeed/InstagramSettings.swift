import Foundation

/// The user's choices for the Instagram view. Stored on the device only.
final class InstagramSettings: ObservableObject {
    private static let prefix = "instagram."
    private let defaults = UserDefaults.standard

    /// Called after any setting changes, so the web view can apply it at once.
    var onChange: (() -> Void)?

    /// Open the chronological "Following" feed instead of "For you".
    @Published var followingFeed: Bool { didSet { store(followingFeed, "followingFeed") } }
    /// Hide sponsored and suggested posts.
    @Published var hideSuggested: Bool { didSet { store(hideSuggested, "hideSuggested") } }
    @Published var hideStories: Bool { didSet { store(hideStories, "hideStories") } }
    @Published var hideComments: Bool { didSet { store(hideComments, "hideComments") } }
    /// An empty home page: only search, profiles and messages.
    @Published var hideFeed: Bool { didSet { store(hideFeed, "hideFeed") } }
    /// Only direct messages.
    @Published var dmsOnly: Bool { didSet { store(dmsOnly, "dmsOnly") } }
    @Published var grayscale: Bool { didSet { store(grayscale, "grayscale") } }

    init() {
        func load(_ key: String, _ fallback: Bool) -> Bool {
            UserDefaults.standard.object(forKey: Self.prefix + key) as? Bool ?? fallback
        }
        followingFeed = load("followingFeed", true)
        hideSuggested = load("hideSuggested", true)
        hideStories = load("hideStories", false)
        hideComments = load("hideComments", false)
        hideFeed = load("hideFeed", false)
        dmsOnly = load("dmsOnly", false)
        grayscale = load("grayscale", false)
    }

    private func store(_ value: Bool, _ key: String) {
        defaults.set(value, forKey: Self.prefix + key)
        onChange?()
    }

    /// The settings as a JSON object for the page scripts.
    var json: String {
        let values: [String: Bool] = [
            "followingFeed": followingFeed,
            "hideSuggested": hideSuggested,
            "hideStories": hideStories,
            "hideComments": hideComments,
            "hideFeed": hideFeed,
            "dmsOnly": dmsOnly,
            "grayscale": grayscale,
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: values, options: [.sortedKeys]),
              let text = String(data: data, encoding: .utf8) else { return "{}" }
        return text
    }
}
