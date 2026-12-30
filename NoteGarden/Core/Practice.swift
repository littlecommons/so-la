import Foundation

enum Clef: String, Codable, CaseIterable, Identifiable {
    case treble, bass, both
    var id: String { rawValue }
    var title: String { rawValue }
}

enum Naming: String, Codable, CaseIterable, Identifiable {
    case letters, solfege
    var id: String { rawValue }
    var title: String { self == .letters ? "A–G" : "Do–Re–Mi" }

    /// What people usually learn where the phone says they live, or in its language. Both come from the
    /// phone's own settings. When neither says, it is Do Re Mi.
    static func usual(region: String? = Locale.current.region?.identifier,
                      language: String? = Locale.preferredLanguages.first) -> Naming {
        let code = language?.split(whereSeparator: { "-_".contains($0) }).first.map { $0.lowercased() }
        func isIn(_ regions: Set<String>, _ languages: Set<String>) -> Bool {
            region.map(regions.contains) == true || code.map(languages.contains) == true
        }
        if isIn(["AD", "AO", "AR", "BE", "BG", "BO", "BR", "CL", "CO", "CR", "CU", "DO", "EC", "ES", "FR", "GQ", "GR", "GT", "HN",
                 "IL", "IT", "LU", "MC", "MD", "MX", "MZ", "NI", "PA", "PE", "PT", "PY", "RO", "RU", "SM", "SV", "TR", "UA", "UY", "VE"],
                ["bg", "ca", "el", "es", "eu", "fr", "gl", "he", "it", "pt", "ro", "ru", "tr", "uk"]) { return .solfege }
        if isIn(["AT", "AU", "CA", "CH", "CN", "CZ", "DE", "DK", "EE", "FI", "GB", "GH", "HK", "HR", "HU", "IE", "IN", "IS", "JM", "KE",
                 "LI", "LV", "MY", "NG", "NL", "NO", "NZ", "PH", "PK", "PL", "RS", "SE", "SG", "SI", "SK", "TT", "US", "ZA"],
                ["cs", "cy", "da", "de", "en", "et", "fi", "ga", "hi", "hr", "hu", "is", "lv", "nb", "nl", "nn", "no", "pl", "sk", "sl",
                 "sr", "sv", "zh"]) { return .letters }
        return .solfege
    }
}

enum Scale: String, Codable, CaseIterable, Identifiable {
    case cMajor, gMajor, dMajor, fMajor, bFlatMajor, aMinor, chromatic
    var id: String { rawValue }
    func title(_ naming: Naming) -> String {
        func name(_ letter: Int, _ accidental: Int = 0) -> String {
            Note(letter: letter, accidental: accidental, octave: 4).name(naming)
        }
        return switch self {
        case .cMajor: "\(name(0)) major"
        case .gMajor: "\(name(4)) major"
        case .dMajor: "\(name(1)) major"
        case .fMajor: "\(name(3)) major"
        case .bFlatMajor: "\(name(6, -1)) major"
        case .aMinor: "\(name(5)) natural minor"
        case .chromatic: "chromatic"
        }
    }
    func accidentals(for letter: Int) -> [Int] {
        switch self {
        case .cMajor, .aMinor: [0]
        case .gMajor: [letter == 3 ? 1 : 0]
        case .dMajor: [letter == 3 || letter == 0 ? 1 : 0]
        case .fMajor: [letter == 6 ? -1 : 0]
        case .bFlatMajor: [letter == 6 || letter == 2 ? -1 : 0]
        case .chromatic: [2, 6].contains(letter) ? [0] : [0, 1]
        }
    }
}

struct Note: Equatable, Hashable, Codable {
    // C, D, E, F, G, A, B. Octave numbers use scientific pitch notation.
    let letter: Int
    let accidental: Int
    let octave: Int
    var staffIndex: Int { octave * 7 + letter }
    var answerID: String { "\(letter):\(accidental)" }
    var symbol: String { accidental == 1 ? "♯" : accidental == -1 ? "♭" : "" }
    func name(_ naming: Naming) -> String {
        (naming == .letters ? ["C", "D", "E", "F", "G", "A", "B"] : ["Do", "Re", "Mi", "Fa", "Sol", "La", "Si"])[letter] + symbol
    }
    func accepts(_ answer: String, naming: Naming) -> Bool {
        func normalize(_ value: String) -> String {
            value.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
                .replacingOccurrences(of: "♯", with: "#")
                .replacingOccurrences(of: "♭", with: "b")
                .replacingOccurrences(of: " ", with: "")
        }
        let value = normalize(answer)
        if value == normalize(name(naming)) { return true }
        // Some learn So and Ti, others Sol and Si.
        let otherName = [4: "So", 6: "Ti"][letter]
        return naming == .solfege && otherName.map { value == normalize($0 + symbol) } == true
    }
}

struct PracticeSettings: Codable, Equatable {
    var clef: Clef = .treble
    var naming: Naming = .letters
    var scale: Scale = .cMajor
    var lowerOctave = 4
    var upperOctave = 5
    var letters: Set<Int> = Set(0...6)
    var multipleChoice = true
    var randomOrder = true

    var notes: [Note] {
        guard (1...6).contains(lowerOctave), (1...6).contains(upperOctave), lowerOctave <= upperOctave else { return [] }
        return (lowerOctave...upperOctave).flatMap { octave in
            (0...6).filter { letters.contains($0) }.flatMap { letter in
                scale.accidentals(for: letter).map { Note(letter: letter, accidental: $0, octave: octave) }
            }
        }
    }
    var isValid: Bool { !notes.isEmpty }

    /// Where to begin when nothing is saved. Whoever has already played keeps the letters they played with.
    static func first(hasPlayed: Bool, usual: Naming = .usual()) -> PracticeSettings {
        PracticeSettings(naming: hasPlayed ? .letters : usual)
    }
}

enum Landmark: String, CaseIterable, Identifiable {
    case cloud, flag, trebleC, trebleG, middle, bassF, bassC, ground, canyon
    var id: String { rawValue }

    var note: Note {
        switch self {
        case .cloud: Note(letter: 0, accidental: 0, octave: 6)
        case .flag: Note(letter: 3, accidental: 0, octave: 5)
        case .trebleC: Note(letter: 0, accidental: 0, octave: 5)
        case .trebleG: Note(letter: 4, accidental: 0, octave: 4)
        case .middle: Note(letter: 0, accidental: 0, octave: 4)
        case .bassF: Note(letter: 3, accidental: 0, octave: 3)
        case .bassC: Note(letter: 0, accidental: 0, octave: 3)
        case .ground: Note(letter: 4, accidental: 0, octave: 2)
        case .canyon: Note(letter: 0, accidental: 0, octave: 2)
        }
    }

    var title: String {
        switch self {
        case .cloud: "cloud"
        case .flag: "flag"
        case .trebleC: "treble"
        case .trebleG: "treble"
        case .middle: "middle"
        case .bassF: "bass"
        case .bassC: "bass"
        case .ground: "ground"
        case .canyon: "canyon"
        }
    }

    func label(_ naming: Naming) -> String { "\(title) \(note.name(naming))" }
}

struct ClefPerformance: Codable, Equatable {
    private(set) var attempts = 0
    private(set) var correct = 0

    mutating func record(correct answerIsCorrect: Bool) {
        attempts += 1
        if answerIsCorrect { correct += 1 }
    }
    var accuracy: Int { attempts == 0 ? 0 : Int(Double(correct) / Double(attempts) * 100) }
}

struct PracticeStats: Codable, Equatable {
    private(set) var sessions = 0
    private(set) var attempts = 0
    private(set) var correct = 0
    private(set) var currentStreak = 0
    private(set) var bestStreak = 0
    private(set) var treble = ClefPerformance()
    private(set) var bass = ClefPerformance()

    var accuracy: Int { attempts == 0 ? 0 : Int(Double(correct) / Double(attempts) * 100) }

    mutating func startSession() {
        sessions += 1
        currentStreak = 0
    }

    mutating func record(correct answerIsCorrect: Bool, clef: Clef) {
        attempts += 1
        if answerIsCorrect {
            correct += 1
            currentStreak += 1
            bestStreak = max(bestStreak, currentStreak)
        } else {
            currentStreak = 0
        }
        switch clef {
        case .treble: treble.record(correct: answerIsCorrect)
        case .bass: bass.record(correct: answerIsCorrect)
        case .both: break
        }
    }
}

struct Question: Equatable {
    let note: Note
    let clef: Clef
    let choices: [Note]
}

struct Exercise {
    private(set) var question: Question?
    private(set) var attempts = 0
    private(set) var correct = 0
    private(set) var streak = 0
    private(set) var answered = false
    private var cursor = 0

    mutating func next(settings: PracticeSettings) {
        next(notes: settings.notes, clef: settings.clef, randomOrder: settings.randomOrder)
    }

    mutating func next(notes: [Note], clef preferredClef: Clef, randomOrder: Bool = true,
                       mixedClefByRegister: Bool = false, asking chosen: Note? = nil) {
        guard !notes.isEmpty else { question = nil; return }
        let note: Note
        if let chosen {
            note = chosen
        } else if randomOrder {
            let alternatives = notes.filter { $0 != question?.note }
            note = (alternatives.isEmpty ? notes : alternatives).randomElement()!
        } else {
            note = notes[cursor % notes.count]
            cursor += 1
        }
        let clef: Clef
        if preferredClef == .both {
            clef = mixedClefByRegister ? (note.octave <= 3 ? .bass : .treble) : (Bool.random() ? .treble : .bass)
        } else {
            clef = preferredClef
        }
        var seen = Set<String>()
        let alternatives = notes.filter { $0.answerID != note.answerID && seen.insert($0.answerID).inserted }.shuffled()
        question = Question(note: note, clef: clef, choices: ([note] + Array(alternatives.prefix(3))).shuffled())
        answered = false
    }

    @discardableResult
    mutating func submit(_ answer: String, naming: Naming) -> Bool? {
        guard !answered, let question else { return nil }
        let result = question.note.accepts(answer, naming: naming)
        attempts += 1
        if result { correct += 1; streak += 1 } else { streak = 0 }
        answered = true
        return result
    }
}
