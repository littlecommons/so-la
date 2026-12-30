import SwiftUI

/// Free play: endless notes from the set chosen in settings.
struct PracticeView: View {
    let store: Store
    let openSettings: () -> Void
    @State private var round = Round()
    @State private var typed = ""

    private var settings: PracticeSettings { store.settings }

    var body: some View {
        Group {
            if let question = round.exercise.question {
                ReadingPage(question: question, notes: round.notes, range: range, naming: settings.naming,
                            selected: round.selected, isRight: round.isRight,
                            typed: settings.multipleChoice ? nil : $typed, nextTitle: "next note",
                            answer: answer, next: next) {
                    HStack {
                        Text(settings.scale.title(settings.naming))
                        Spacer()
                        Text(score)
                    }
                    .font(.subheadline).foregroundStyle(Theme.fieldSoft)
                    .padding(.vertical, 6)
                } resting: {
                    Text(round.exercise.streak > 1 ? "\(round.exercise.streak) in a row" : "take your time")
                }
            } else {
                Theme.field.ignoresSafeArea()
            }
        }
        .barTitle("free play", on: Theme.field)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("settings", systemImage: "slider.horizontal.3", action: openSettings).labelStyle(.iconOnly)
            }
        }
        .onAppear { if round.notes.isEmpty { next() } }
        .onChange(of: settings) {
            round = Round()
            next()
        }
    }

    private var range: StaffRange {
        let clefs: [Clef] = settings.clef == .both ? [.treble, .bass] : [settings.clef]
        // Both clefs share one size, so the staff holds still when the clef changes.
        return clefs.map { clef in
            // With room for the landmarks a missed note is counted from.
            let landmarks = settings.notes.compactMap { Landmark.nearest(to: $0, in: clef) }.filter { abs($0.steps) <= 4 }.map(\.landmark.note)
            return StaffRange(notes: settings.notes + landmarks) { _ in clef }
        }
            .reduce(into: StaffRange()) {
                $0.lowest = min($0.lowest, $1.lowest)
                $0.highest = max($0.highest, $1.highest)
            }
    }

    private var score: String {
        round.exercise.attempts == 0 ? "" : "\(round.exercise.correct) of \(round.exercise.attempts) right"
    }

    private func answer(_ text: String, selected: String?) {
        guard let clef = round.exercise.question?.clef,
              let isRight = round.answer(text, selected: selected, naming: settings.naming) else { return }
        store.record(isRight, clef: clef, isFirst: round.exercise.attempts == 1)
    }

    private func next() {
        typed = ""
        round.ask(settings)
    }
}
