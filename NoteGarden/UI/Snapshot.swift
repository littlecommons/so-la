#if DEBUG
import Foundation

/// Opens a screen straight away, to take pictures of it. Debug builds only.
/// For example: `simctl launch <device> <bundle id> -screen play -level 4 -done 5`
@MainActor enum Snapshot {
    static func apply(store: Store, path: inout [Route], showsSettings: inout Bool) {
        let arguments = UserDefaults.standard
        guard let screen = arguments.string(forKey: "screen") else { return }
        let level = max(arguments.integer(forKey: "level"), 1)
        if let naming = arguments.string(forKey: "naming").flatMap(Naming.init) { store.settings.naming = naming }
        if arguments.object(forKey: "done") != nil {
            var progress = LevelProgress()
            for level in Level.all.prefix(arguments.integer(forKey: "done")) { progress.record(score: level.questionCount - level.id % 3, for: level) }
            store.progress = progress
            var stats = PracticeStats()
            stats.startSession()
            for index in 0..<164 { stats.record(correct: index % 7 != 0, clef: index % 3 == 0 ? .bass : .treble) }
            store.stats = stats
        }
        switch screen {
        case "levels": path = [.levels]
        case "order": path = [.levels, .order]
        case "intro": path = [.levels, .intro(level)]
        case "notes": path = [.levels, .intro(level), .notes(level)]
        case "play": path = [.levels, .intro(level)] + (Level.all[level - 1].hasNotesPage ? [.notes(level)] : []) + [.play(level)]
        case "free": path = [.freePlay]
        case "stats": path = [.stats]
        case "help": path = [.help]
        case "settings": showsSettings = true
        default: break
        }
    }
}
#endif
