import Foundation

/// Where a note sits on the five lines. Step 0 is the bottom line, 1 the space above it, 8 the top line.
extension Note {
    /// The natural note at this place.
    init(staffIndex: Int) { self.init(letter: staffIndex % 7, accidental: 0, octave: staffIndex / 7) }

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
    /// Their names, from the lowest up, such as "flag F and cloud C".
    static func list(_ landmarks: [Landmark], _ naming: Naming) -> String {
        landmarks.sorted { $0.note.staffIndex < $1.note.staffIndex }.map { $0.label(naming) }.joined(separator: " and ")
    }

    /// How to count to a note from a landmark. Steps go up, and below zero they go down.
    struct Count: Equatable {
        let landmark: Landmark
        let steps: Int

        /// Such as "two steps up from middle C".
        func words(_ naming: Naming) -> String {
            let number = ["no", "one", "two", "three", "four"]
            let count = number.indices.contains(abs(steps)) ? number[abs(steps)] : "\(abs(steps))"
            return "\(count) \(abs(steps) == 1 ? "step" : "steps") \(steps > 0 ? "up" : "down") from \(landmark.label(naming))"
        }

        /// Every place on the way, from the landmark to the note.
        var path: [Note] {
            let start = landmark.note.staffIndex
            return stride(from: start, through: start + steps, by: steps < 0 ? -1 : 1).map(Note.init(staffIndex:))
        }
    }

    /// The nearest landmark on this staff. When two are equally near, the lower one, because counting up is easier.
    static func nearest(to note: Note, in clef: Clef, from landmarks: [Landmark] = allCases) -> Count? {
        let middle = Landmark.middle.note.staffIndex
        return landmarks
            .filter { clef == .bass ? $0.note.staffIndex <= middle : $0.note.staffIndex >= middle }
            .map { Count(landmark: $0, steps: note.staffIndex - $0.note.staffIndex) }
            .min { (abs($0.steps), -$0.steps) < (abs($1.steps), -$1.steps) }
    }

    /// Where to start counting from for a note, if a landmark is near enough to help.
    static func hint(for note: Note, in clef: Clef, naming: Naming, from landmarks: [Landmark] = allCases) -> String? {
        guard let count = nearest(to: note, in: clef, from: landmarks), abs(count.steps) <= 4 else { return nil }
        if count.steps != 0 { return count.words(naming) }
        let name = count.landmark.label(naming)
        return note.accidental == 0 ? "it’s \(name), a landmark" : "where \(name) sits"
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
