import Foundation

/// Where a note sits on the five lines. Step 0 is the bottom line, 1 the space above it, 8 the top line.
extension Note {
    func step(in clef: Clef) -> Int {
        // The bottom line is G2 in bass and E4 in treble.
        staffIndex - (clef == .bass ? 18 : 30)
    }

    /// The short lines this note needs outside the staff.
    func ledgerSteps(in clef: Clef) -> [Int] {
        let step = step(in: clef)
        if step < 0 { return Array(stride(from: -2, through: step, by: -2)) }
        if step > 8 { return Array(stride(from: 10, through: step, by: 2)) }
        return []
    }

    /// The position in words, such as "on the second line". It says what the eye sees, never the note's name.
    func place(in clef: Clef) -> String {
        let step = step(in: clef)
        switch step {
        case 0: return "on the bottom line"
        case 4: return "on the middle line"
        case 8: return "on the top line"
        case 1...7:
            let count = Self.ordinal(step / 2 + 1)
            return step.isMultiple(of: 2) ? "on the \(count) line" : "in the \(count) space"
        case -1: return "just below the staff"
        case 9: return "just above the staff"
        default:
            let side = step < 0 ? "below" : "above"
            let distance = step < 0 ? -step : step - 8
            let count = Self.ordinal(distance / 2)
            return "\(distance.isMultiple(of: 2) ? "on" : "just \(side)") the \(count) ledger line \(side) the staff"
        }
    }

    /// For VoiceOver: enough to answer with, without giving the answer away.
    func spokenPlace(in clef: Clef) -> String {
        let sign = accidental == 1 ? ", with a sharp" : accidental == -1 ? ", with a flat" : ""
        return "a note \(place(in: clef))\(sign), \(clef.title) clef"
    }

    private static func ordinal(_ number: Int) -> String {
        let words = ["zeroth", "first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth"]
        return words.indices.contains(number) ? words[number] : "\(number)th"
    }
}

extension Landmark {
    /// Where to start counting from for a note, if a landmark is near enough to help.
    static func hint(for note: Note, in clef: Clef, naming: Naming, from landmarks: [Landmark] = allCases) -> String? {
        let nearby = landmarks.filter {
            clef == .bass ? $0.note.staffIndex <= Landmark.middle.note.staffIndex : $0.note.staffIndex >= Landmark.middle.note.staffIndex
        }
        guard let landmark = nearby.min(by: {
            abs($0.note.staffIndex - note.staffIndex) < abs($1.note.staffIndex - note.staffIndex)
        }) else { return nil }
        let steps = note.staffIndex - landmark.note.staffIndex
        switch abs(steps) {
        case 0: return note.accidental == 0 ? "it’s \(landmark.label(naming)), a landmark" : "where \(landmark.label(naming)) sits"
        case 1: return "one step \(steps > 0 ? "above" : "below") \(landmark.label(naming))"
        case 2...4: return "\(["two", "three", "four"][abs(steps) - 2]) steps \(steps > 0 ? "above" : "below") \(landmark.label(naming))"
        default: return nil
        }
    }
}

/// The lowest and highest steps a staff has to show, so its size holds still between questions.
struct StaffRange: Equatable {
    var lowest = 0
    var highest = 8

    init() {}
    init(notes: [Note], clef: (Note) -> Clef) {
        for note in notes {
            let step = note.step(in: clef(note))
            lowest = min(lowest, step)
            highest = max(highest, step)
        }
    }
}
