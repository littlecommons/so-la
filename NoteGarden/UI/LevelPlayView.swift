import SwiftUI

struct LevelPlayView: View {
    let level: Level
    let store: Store
    let openNext: () -> Void
    let back: () -> Void
    @State private var round = Round()
    @State private var isFinished = false

    private var naming: Naming { store.settings.naming }
    private var correct: Int { round.exercise.correct }

    var body: some View {
        Group {
            if isFinished {
                LevelResult(level: level, notes: round.notes, correct: correct, naming: naming,
                            openNext: openNext, retry: start, back: back)
            } else if let question = round.exercise.question {
                ReadingPage(question: question, notes: round.notes,
                            range: StaffRange(notes: level.notes + level.review, clef: level.displayClef), naming: naming, landmarks: level.landmarks,
                            selected: round.selected, isRight: round.isRight,
                            nextTitle: round.notes.count == level.questionCount ? "see how it went" : "next note",
                            answer: answer, next: next) {
                    ProgressHeads(marks: round.notes.map(\.isRight), count: level.questionCount)
                        .padding(.vertical, 6)
                } resting: {
                    Text("\(level.passCount) of \(level.questionCount) to pass")
                }
            } else {
                Theme.field.ignoresSafeArea()
            }
        }
        .barTitle(level.title(naming), on: Theme.field)
        .onAppear { if round.notes.isEmpty { start() } }
    }

    private func start() {
        round = Round()
        isFinished = false
        round.ask(level)
    }

    private func answer(_ text: String, selected: String?) {
        guard let clef = round.exercise.question?.clef,
              let isRight = round.answer(text, selected: selected, naming: naming) else { return }
        store.record(isRight, clef: clef, isFirst: round.exercise.attempts == 1)
        // Saved with the last answer, so leaving before the result doesn't lose the level.
        if round.exercise.attempts == level.questionCount { store.progress.record(score: correct, for: level) }
    }

    private func next() {
        if round.exercise.attempts == level.questionCount { isFinished = true } else { round.ask(level) }
    }
}

/// How far along a level is: a small notehead for each question, filled when it was read right.
struct ProgressHeads: View {
    let marks: [Bool?]
    let count: Int
    @ScaledMetric(relativeTo: .caption) private var scaled = 11
    /// Grows with the text, as far as 15 still fit side by side on a phone.
    private var height: CGFloat { min(scaled, 14) }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(0..<count, id: \.self) { index in
                let mark = marks.indices.contains(index) ? marks[index] : nil
                Group {
                    if mark == true {
                        Notehead().fill(Theme.ink)
                    } else if mark == false {
                        Notehead().stroke(Theme.ink, lineWidth: 1.6)
                    } else {
                        Circle().fill(Theme.ink.opacity(index == marks.firstIndex(of: nil) ? 1 : 0.35))
                            .frame(width: height * 0.42)
                    }
                }
                .frame(width: height * Notehead.ratio, height: height)
                .frame(maxWidth: .infinity)
            }
        }
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity)
        .accessibilityElement()
        .accessibilityLabel("question \(min(marks.count, count)) of \(count), \(marks.filter { $0 == true }.count) right")
    }
}

private struct LevelResult: View {
    let level: Level
    let notes: [ReadNote]
    let correct: Int
    let naming: Naming
    let openNext: () -> Void
    let retry: () -> Void
    let back: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    private var passed: Bool { correct >= level.passCount }
    private var next: Level? { Level.all.first { $0.id == level.id + 1 } }

    var body: some View {
        GeometryReader { screen in
            let layout = ScreenLayout(screen, isLargeText: typeSize.isAccessibilitySize)
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(correct) of \(level.questionCount)")
                            .font(.system(size: 64, weight: .medium, design: .serif)).tracking(-1.5)
                            .accessibilityLabel("\(correct) of \(level.questionCount) right")
                            .accessibilityAddTraits(.isHeader)
                        Text(message).font(.title3).foregroundStyle(Theme.fieldSoft)
                    }
                    .padding(.horizontal, layout.margin)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("the melody you read").font(.subheadline).foregroundStyle(Theme.fieldSoft)
                            .padding(.horizontal, layout.margin)
                        ForEach(lines.indices, id: \.self) { index in
                            StaffLine(notes: lines[index].map(\.note), clef: level.displayClef,
                                      marks: lines[index].map { $0.isRight == true }, margin: layout.margin)
                                .frame(height: 150)
                        }
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(spokenMelody)

                    VStack(spacing: 14) {
                        if passed, next != nil {
                            Button("next level", action: openNext).buttonStyle(MainButtonStyle())
                        } else if !passed {
                            Button("try again", action: retry).buttonStyle(MainButtonStyle())
                        }
                        Button("back to the lesson", action: back)
                            .font(.body.weight(.medium)).foregroundStyle(Theme.accent)
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, layout.margin)
                }
                .padding(.vertical, 24)
                .frame(minHeight: screen.size.height, alignment: .center)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .foregroundStyle(Theme.ink)
        .fontDesign(.serif)
        .background(Theme.field.ignoresSafeArea())
    }

    private var message: String {
        if !passed { return "\(level.passCount) opens the next level. the open notes below are the ones to look at again." }
        let learned = level.newLandmarks.isEmpty ? "" : "you learned \(level.id == 1 ? "your first landmark" : level.newLandmarks.count == 1 ? "a landmark" : "two landmarks"), \(Landmark.list(level.newLandmarks, naming)). "
        guard let next else { return "that was the last level. you can read the full staff." }
        return "\(learned)level \(next.id) is open: \(next.title(naming))."
    }

    /// Few notes to a line, so they stay large enough to read.
    private var lines: [[ReadNote]] {
        let half = notes.count > 10 ? 8 : 5
        return stride(from: 0, to: notes.count, by: half).map { Array(notes[$0..<min($0 + half, notes.count)]) }
    }

    private var spokenMelody: String {
        "the notes you read: " + notes.map { "\($0.note.name(naming))\($0.isRight == true ? "" : ", missed")" }.joined(separator: ", ")
    }
}
