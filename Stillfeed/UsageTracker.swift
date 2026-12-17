import Foundation
import Combine

/// Counts today's time in the app and the posts seen today. Kept on the device.
@MainActor
final class UsageTracker: ObservableObject {
    @Published private(set) var secondsToday: Int = 0
    @Published private(set) var postsToday: Int = 0

    private let defaults = UserDefaults.standard
    private var timer: AnyCancellable?

    init() {
        rollOverIfNewDay()
        secondsToday = defaults.integer(forKey: "usage.seconds")
        postsToday = defaults.integer(forKey: "usage.posts")
    }

    /// Start counting while the app is in front.
    func resume() {
        rollOverIfNewDay()
        timer = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in self?.tick() }
    }

    func pause() {
        timer = nil
        defaults.set(secondsToday, forKey: "usage.seconds")
    }

    func countPost() {
        rollOverIfNewDay()
        postsToday += 1
        defaults.set(postsToday, forKey: "usage.posts")
    }

    var label: String {
        let minutes = secondsToday / 60
        let seconds = secondsToday % 60
        let time = String(format: "%d:%02d", minutes, seconds)
        return postsToday == 1 ? "\(time) · 1 Beitrag" : "\(time) · \(postsToday) Beiträge"
    }

    private func tick() {
        rollOverIfNewDay()
        secondsToday += 1
        if secondsToday % 15 == 0 { defaults.set(secondsToday, forKey: "usage.seconds") }
    }

    private func rollOverIfNewDay() {
        let today = Self.dayKey(Date())
        if defaults.string(forKey: "usage.day") != today {
            defaults.set(today, forKey: "usage.day")
            defaults.set(0, forKey: "usage.seconds")
            defaults.set(0, forKey: "usage.posts")
            secondsToday = 0
            postsToday = 0
        }
    }

    private static func dayKey(_ date: Date) -> String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return "\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
    }
}
