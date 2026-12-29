import SwiftUI

struct LevelIntroView: View {
    let level: Level
    let store: Store
    let start: () -> Void
    @ScaledMetric(relativeTo: .headline) private var staffHeight = 190

    private var naming: Naming { store.settings.naming }
    private func name(_ letter: Int) -> String { Note(letter: letter, accidental: 0, octave: 4).name(naming) }

    var body: some View {
        Spread(spacing: 30) {
            VStack(alignment: .leading, spacing: 8) {
                Text(level.id == 1 ? "first, find middle \(name(0))" : level.title(naming))
                    .font(.largeTitle.weight(.medium)).accessibilityAddTraits(.isHeader)
                Text(level.id == 1 ? "then count up, one line or space at a time." : level.subtitle + ".")
                    .font(.title3).foregroundStyle(Theme.soft)
            }
            .column()

            VStack(alignment: .leading, spacing: 8) {
                Text(level.id == 1 ? "your first three notes" : "notes to look for")
                    .font(.title2.weight(.medium)).accessibilityAddTraits(.isHeader)
                Text(level.teaching(naming))
            }
            .column()
        } second: {
            // By now every landmark has had its own level.
            if level.id == 8 { LandmarkMethodView(naming: naming) } else { notes }

            Text(level.id == 1 ? "start at middle \(name(0)) and move up one step for each next note."
                 : Set(level.notes).isSubset(of: shown) ? "these are the only notes in the quiz."
                 : "use these as anchors. the quiz can also ask about the notes between them.")
                .foregroundStyle(Theme.soft)
                .column()
        } foot: {
            VStack(spacing: 6) {
                Button(store.progress.isComplete(level) ? "practice again" : "start level \(level.id)", action: start)
                    .buttonStyle(MainButtonStyle())
                Text("\(level.questionCount) questions, \(level.passCount) right to pass")
                    .font(.footnote).foregroundStyle(Theme.soft)
            }
            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
            .padding(.horizontal, 24).padding(.top, 12).padding(.bottom, 6)
            .frame(maxWidth: .infinity)
            .background(Theme.paper)
        }
        .paperPage("level \(level.id)")
    }

    private var shown: Set<Note> { Set(level.id == 8 ? Landmark.allCases.map(\.note) : level.focus) }

    /// The level's own notes.
    private var notes: some View {
        VStack(spacing: 0) {
            ForEach(staves.indices, id: \.self) { index in
                StaffLine(notes: staves[index], clef: level.displayClef, margin: 24, widest: 640, largest: 20,
                          labels: staves[index].map { "\($0.name(naming))\($0.octave)" })
                    .frame(height: staffHeight)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .background(Theme.field)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(level.focus.map { note in
            "\(note.name(naming))\(note.octave), \(note.place(in: level.displayClef(for: note))), \(level.displayClef(for: note).title) clef"
        }.joined(separator: ". "))
    }

    /// One staff for each clef.
    private var staves: [[Note]] {
        [Clef.bass, .treble].map { clef in level.focus.filter { level.displayClef(for: $0) == clef } }.filter { !$0.isEmpty }
    }
}

extension View {
    /// A comfortable width for reading, centered on large screens.
    func column() -> some View {
        frame(maxWidth: 592, alignment: .leading)
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity)
    }
}
