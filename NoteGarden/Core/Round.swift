import Foundation

/// A note that has been on the staff, and how it was read. `isRight` is nil while it waits for an answer.
struct ReadNote: Identifiable, Equatable {
    let id: Int
    let note: Note
    let clef: Clef
    var isRight: Bool?
}

/// A run of questions and the notes it has left on the staff.
struct Round {
    private(set) var exercise = Exercise()
    private(set) var notes: [ReadNote] = []
    /// The multiple choice answer that was tapped.
    private(set) var selected: String?

    var isRight: Bool? { exercise.answered ? notes.last?.isRight : nil }

    mutating func ask(_ settings: PracticeSettings) {
        exercise.next(settings: settings)
        place()
    }

    mutating func ask(_ level: Level) {
        let review = level.reviewQuestions.contains(notes.count)
            ? level.review.filter { landmark in !notes.contains { $0.note == landmark } }.randomElement() : nil
        exercise.next(notes: level.notes, clef: level.clef, mixedClefByRegister: true, asking: review)
        place()
    }

    /// Nil when this question already has an answer.
    mutating func answer(_ text: String, selected: String?, naming: Naming) -> Bool? {
        guard !notes.isEmpty, let result = exercise.submit(text, naming: naming) else { return nil }
        self.selected = selected
        notes[notes.count - 1].isRight = result
        return result
    }

    private mutating func place() {
        selected = nil
        guard let question = exercise.question else { return }
        notes.append(ReadNote(id: (notes.last?.id ?? -1) + 1, note: question.note, clef: question.clef))
        // Only the latest ones fit on the staff.
        if notes.count > 60 { notes.removeFirst(notes.count - 60) }
    }
}
