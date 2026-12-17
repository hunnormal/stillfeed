import SwiftUI

@main
struct StillfeedApp: App {
    @StateObject private var settings: InstagramSettings
    @StateObject private var instagram: InstagramWebController
    @StateObject private var usage = UsageTracker()

    init() {
        // The web view is created here, at launch, so Instagram starts loading
        // before the first screen appears.
        let settings = InstagramSettings()
        _settings = StateObject(wrappedValue: settings)
        _instagram = StateObject(wrappedValue: InstagramWebController(settings: settings))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(settings)
                .environmentObject(instagram)
                .environmentObject(usage)
        }
    }
}
