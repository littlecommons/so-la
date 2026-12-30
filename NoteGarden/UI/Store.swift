import Foundation
import Observation

/// Settings, stats and level progress, kept on the device. The keys and formats are the ones the
/// first version of the app used, so don't rename them.
@MainActor @Observable final class Store {
    var settings = PracticeSettings() { didSet { save(settings, "practiceSettings") } }
    var stats = PracticeStats() { didSet { save(stats, "practiceStats") } }
    var progress = LevelProgress() { didSet { save(progress, "levelProgress") } }

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let saved: PracticeStats = load("practiceStats") { stats = saved }
        if let saved: LevelProgress = load("levelProgress") { progress = saved }
        if let saved: PracticeSettings = load("practiceSettings"), saved.isValid {
            settings = saved
        } else {
            // Kept from the first launch on, so the names don't change when the phone's region does.
            settings = .first(hasPlayed: stats != PracticeStats() || progress != LevelProgress())
            save(settings, "practiceSettings")
        }
    }

    /// Counts an answer. The first one of a round also starts a session.
    func record(_ isRight: Bool, clef: Clef, isFirst: Bool) {
        var updated = stats
        if isFirst { updated.startSession() }
        updated.record(correct: isRight, clef: clef)
        stats = updated
    }

    private func load<Value: Decodable>(_ key: String) -> Value? {
        defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(Value.self, from: $0) }
    }

    private func save(_ value: some Encodable, _ key: String) {
        if let data = try? JSONEncoder().encode(value) { defaults.set(data, forKey: key) }
    }
}
