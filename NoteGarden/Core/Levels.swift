import Foundation

struct Level: Identifiable {
    let id: Int
    let subtitle: String
    let clef: Clef
    let notes: [Note]
    let focus: [Note]
    let questionCount: Int
    let passCount: Int

    func displayClef(for note: Note) -> Clef {
        clef == .both ? (note.octave <= 3 ? .bass : .treble) : clef
    }

    /// The landmarks met so far, in this level and the ones before it.
    var landmarks: [Landmark] {
        let met = Set(Level.all.prefix(id).flatMap(\.notes))
        return Landmark.allCases.filter { met.contains($0.note) }
    }

    func title(_ naming: Naming) -> String {
        func name(_ letter: Int) -> String { Note(letter: letter, accidental: 0, octave: 4).name(naming) }
        return switch id {
        case 1: "around middle \(name(0))"
        case 2: "treble \(name(4))"
        case 3: "treble \(name(0))"
        case 4: "flag \(name(3)) to cloud \(name(0))"
        case 5: "bass \(name(3))"
        case 6: "bass \(name(0))"
        case 7: "ground \(name(4)) to canyon \(name(0))"
        case 8: "nine landmarks"
        case 9: "treble lines and spaces"
        case 10: "bass lines and spaces"
        case 11: "sharps and flats"
        default: "the full staff"
        }
    }

    func teaching(_ naming: Naming) -> String {
        func name(_ letter: Int) -> String { Note(letter: letter, accidental: 0, octave: 4).name(naming) }
        return switch id {
        case 1: "middle \(name(0))4 has a short line of its own below the staff, called a ledger line. each line or space up is the next note: \(name(1))4 is just above it, then \(name(2))4 sits on the bottom line."
        case 2: "the treble clef curls around \(name(4))4 on the second line from the bottom. count outward to find its neighbors."
        case 3: "treble \(name(0))5 sits in the third space from the bottom. count upward through the next line and space."
        case 4: "flag \(name(3))5 is on the top treble line. cloud \(name(0))6 is two ledger lines above it. count every space and line on the way."
        case 5: "bass \(name(3))3 is on the second line from the top. use it to name nearby notes on the lower staff."
        case 6: "bass \(name(0))3 is in the second space from the bottom. count up and down from that anchor."
        case 7: "ground \(name(4))2 is on the bottom bass line. canyon \(name(0))2 is two ledger lines below it."
        case 8: "find each landmark in its own clef. the same note name can appear in different octaves; use the staff position to orient yourself."
        case 9: "read every natural note from the bottom treble line up to cloud \(name(0))6. each line or space is one step."
        case 10: "read every natural note from canyon \(name(0))2 up to the top bass line. use the bass landmarks when you lose your place."
        case 11: "a ♯ raises a note by one semitone, and a ♭ lowers it by one semitone. name the letter or syllable and the symbol together."
        default: "use all your landmarks, count through unfamiliar notes, and watch for ♯ and ♭. both clefs can appear."
        }
    }

    static let all: [Level] = {
        func n(_ letter: Int, _ octave: Int, _ accidental: Int = 0) -> Note {
            Note(letter: letter, accidental: accidental, octave: octave)
        }
        func natural(_ first: Note, _ last: Note) -> [Note] {
            (first.staffIndex...last.staffIndex).map { index in n(index % 7, index / 7) }
        }
        let middle = [n(0, 4), n(1, 4), n(2, 4)]
        let trebleG = [n(3, 4), n(4, 4), n(5, 4), n(6, 4)]
        let trebleC = [n(0, 5), n(1, 5), n(2, 5)]
        let high = natural(n(3, 5), n(0, 6))
        let bassF = natural(n(1, 3), n(5, 3))
        let bassC = natural(n(5, 2), n(2, 3))
        let low = natural(n(0, 2), n(4, 2))
        let landmarks = Landmark.allCases.map(\.note)
        let treble = natural(n(2, 4), n(0, 6))
        let bass = natural(n(0, 2), n(5, 3))
        let accidentals = [n(3, 4, 1), n(0, 5, 1), n(4, 4, 1), n(6, 4, -1),
                           n(2, 5, -1), n(5, 4, -1), n(1, 5, -1)]
        return [
            Level(id: 1, subtitle: "meet the center and count upward", clef: .treble,
                  notes: middle, focus: middle, questionCount: 10, passCount: 8),
            Level(id: 2, subtitle: "read around the treble clef curl", clef: .treble,
                  notes: trebleG, focus: trebleG, questionCount: 10, passCount: 8),
            Level(id: 3, subtitle: "climb to the treble spaces", clef: .treble,
                  notes: trebleC, focus: trebleC, questionCount: 10, passCount: 8),
            Level(id: 4, subtitle: "meet the notes above the staff", clef: .treble,
                  notes: high, focus: [n(3, 5), n(0, 6)], questionCount: 10, passCount: 8),
            Level(id: 5, subtitle: "start reading the lower staff", clef: .bass,
                  notes: bassF, focus: [n(1, 3), n(3, 3), n(5, 3)], questionCount: 10, passCount: 8),
            Level(id: 6, subtitle: "count through the bass clef spaces", clef: .bass,
                  notes: bassC, focus: [n(5, 2), n(0, 3), n(2, 3)], questionCount: 10, passCount: 8),
            Level(id: 7, subtitle: "explore the notes below the bass staff", clef: .bass,
                  notes: low, focus: [n(0, 2), n(2, 2), n(4, 2)], questionCount: 10, passCount: 8),
            Level(id: 8, subtitle: "recognize the landmarks in both clefs", clef: .both,
                  notes: landmarks, focus: [n(0, 2), n(0, 3), n(0, 4), n(0, 5), n(0, 6)],
                  questionCount: 10, passCount: 8),
            Level(id: 9, subtitle: "read every natural treble note", clef: .treble,
                  notes: treble, focus: [n(2, 4), n(4, 4), n(0, 5), n(3, 5), n(0, 6)],
                  questionCount: 10, passCount: 8),
            Level(id: 10, subtitle: "read every natural bass note", clef: .bass,
                  notes: bass, focus: [n(0, 2), n(4, 2), n(0, 3), n(3, 3), n(5, 3)],
                  questionCount: 10, passCount: 8),
            Level(id: 11, subtitle: "name notes with ♯ and ♭", clef: .treble,
                  notes: accidentals, focus: [n(3, 4, 1), n(6, 4, -1), n(0, 5, 1), n(2, 5, -1)],
                  questionCount: 10, passCount: 8),
            Level(id: 12, subtitle: "bring both clefs and accidentals together", clef: .both,
                  notes: natural(n(0, 2), n(0, 6)) + accidentals,
                  focus: [n(0, 2), n(0, 3), n(0, 4), n(0, 5), n(3, 4, 1), n(6, 4, -1)],
                  questionCount: 15, passCount: 12)
        ]
    }()
}

struct LevelProgress: Codable, Equatable {
    private(set) var bestScores: [Int: Int] = [:]
    private(set) var attempts: [Int: Int] = [:]

    func bestScore(for level: Level) -> Int? { bestScores[level.id] }
    func isComplete(_ level: Level) -> Bool { (bestScores[level.id] ?? 0) >= level.passCount }
    func isUnlocked(_ level: Level) -> Bool {
        level.id == 1 || Level.all.first(where: { $0.id == level.id - 1 }).map(isComplete) == true
    }
    var completedCount: Int { Level.all.filter(isComplete).count }

    mutating func record(score: Int, for level: Level) {
        guard (0...level.questionCount).contains(score) else { return }
        bestScores[level.id] = max(bestScores[level.id] ?? 0, score)
        attempts[level.id, default: 0] += 1
    }
}
