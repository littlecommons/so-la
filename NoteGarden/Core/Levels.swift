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

    /// The landmarks this level teaches. The last levels use the ones already met.
    var newLandmarks: [Landmark] {
        let known = id == 1 ? [] : Level.all[id - 2].landmarks
        return landmarks.filter { !known.contains($0) }
    }

    /// The notes to show in the lesson, in rows from the lowest up: the level's own, and the landmarks they are
    /// counted from. The levels that only use landmarks have none.
    var lesson: [[Note]] {
        func note(_ index: Int) -> Note { Note(staffIndex: index) }
        func sign(_ index: Int, _ accidental: Int) -> Note { Note(letter: index % 7, accidental: accidental, octave: index / 7) }
        switch id {
        case 8, 12: return []
        // From one C to the next.
        case 9: return [(28...35).map(note), (35...42).map(note)]
        case 10: return [(14...21).map(note), (21...26).map(note)]
        case 11: return [[sign(31, 1), note(32), sign(34, -1), note(35), sign(35, 1)]]
        default:
            let landmarks = notes.compactMap { Landmark.nearest(to: $0, in: clef, from: landmarks)?.landmark.note }
            return [Set(notes + landmarks).sorted { $0.staffIndex < $1.staffIndex }]
        }
    }

    /// Landmarks from earlier levels that come back in this quiz, so they aren't forgotten.
    var review: [Note] {
        guard !newLandmarks.isEmpty else { return [] }
        return landmarks.map(\.note).filter { note in
            !notes.contains(note) && (clef == .bass ? note.staffIndex <= Landmark.middle.note.staffIndex : note.staffIndex >= Landmark.middle.note.staffIndex)
        }
    }

    /// Which questions ask for an earlier landmark, counting from 0. Never more than two, so the pass mark stays fair.
    var reviewQuestions: [Int] { review.isEmpty ? [] : review.count == 1 ? [4] : [3, 7] }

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

    /// Where to find the new landmarks (for one, it goes on from its name), or how to use the ones already met.
    func teaching(_ naming: Naming) -> String {
        func name(_ letter: Int) -> String { Note(letter: letter, accidental: 0, octave: 4).name(naming) }
        return switch id {
        case 1: "has a short line of its own just below the staff, called a ledger line."
        case 2: "is on the second line from the bottom. the treble clef curls around it."
        case 3: "is in the third space from the bottom."
        case 4: "flag \(name(3)) is on the top line, and cloud \(name(0)) is two ledger lines above it."
        case 5: "is on the fourth line from the bottom, between the two dots of the bass clef."
        case 6: "is in the second space from the bottom."
        case 7: "ground \(name(4)) is on the bottom line, and canyon \(name(0)) is two ledger lines below it."
        case 8: "you have met all nine. this quiz asks only for landmarks, so take your time and know them by heart."
        case 9, 10: "you know these five. no note on this staff is more than two steps from one of them."
        case 11: "a ♯ raises a note a little, and a ♭ lowers it. the line or space stays the same, so count as before, then add the sign."
        default: "nine landmarks, both clefs, ♯ and ♭. find the nearest landmark, count, then add the sign."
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
