import SwiftUI

/// The first page of level 1: the names go in order, and each line or space is the next one.
struct NoteOrderView: View {
    let naming: Naming
    let next: () -> Void

    var body: some View {
        Spread(spacing: 26) {
            VStack(alignment: .leading, spacing: 8) {
                Text("the order of the notes").font(.largeTitle.weight(.medium)).accessibilityAddTraits(.isHeader)
                Text("know this already? go right on.").font(.title3).foregroundStyle(Theme.soft)
            }
            .column()
        } second: {
            NoteOrder(naming: naming, strong: 3)
        } foot: {
            LessonButton("next, your first landmark", action: next)
        }
        .paperPage("level 1")
    }
}

/// The order of the names, climbing the staff. Also shown in help.
struct NoteOrder: View {
    let naming: Naming
    /// How many notes stand out, from middle C up.
    var strong = 8

    private func names(from letter: Int) -> String {
        (0..<7).map { Note(letter: (letter + $0) % 7, accidental: 0, octave: 4).name(naming) }.joined(separator: " ")
    }
    private var c: String { Landmark.middle.note.name(naming) }
    private var first: Int { naming == .letters ? 5 : 0 }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            VStack(alignment: .leading, spacing: 4) {
                Text(names(from: first)).font(.title2.weight(.medium))
                Text(naming == .letters ? "then A again. counting up from C goes \(names(from: 0)), then C again." : "then \(c) again, and so on.")
            }
            .column()
            StepStaff(orderIn: naming, strong: strong)
            Text("going up, each line or space is the next name. going down, it’s the same order backwards.").column()
        }
    }
}
