import SwiftUI

struct LevelPlayView: View {
    let level: Level
    let store: Store
    let openNext: () -> Void
    let back: () -> Void
    let openMenu: () -> Void
    @State private var round = Round()
    @State private var isFinished = false

    private var naming: Naming { store.settings.naming }
    private var correct: Int { round.exercise.correct }

    var body: some View {
        Group {
            if isFinished {
                LevelResult(level: level, notes: round.notes, correct: correct, naming: naming,
                            openNext: openNext, retry: start, back: back, openMenu: openMenu)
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
    let openMenu: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    private var passed: Bool { correct >= level.passCount }
    private var next: Level? { Level.all.first { $0.id == level.id + 1 } }

    var body: some View {
        GeometryReader { screen in
            let layout = ScreenLayout(screen, isLargeText: typeSize.isAccessibilitySize)
            if layout.style == .beside {
                TwoParts(layout: layout, share: 0.46) {
                    VStack(spacing: 0) {
                        page { score(margin: 24) }
                        choices(isShort: layout.isShort)
                    }
                } second: {
                    page { melody(margin: 24, width: layout.controlsWidth(share: 0.46), room: layout.isShort ? 224 : 400) }
                }
            } else if typeSize.isAccessibilitySize {
                // The choices would leave no room to read, so they come at the end.
                page { score(margin: layout.margin); melody(margin: layout.margin, width: screen.size.width, room: 400); choices() }
            } else {
                TwoParts(layout: layout) {
                    page {
                        score(margin: layout.margin)
                        if layout.foldDown == nil {
                            // What the text and the buttons leave, so the staffs stay above them.
                            melody(margin: layout.margin, width: screen.size.width, room: screen.size.height - 415)
                        }
                    }
                } second: {
                    VStack(spacing: 0) {
                        if layout.foldDown != nil { page { melody(margin: layout.margin, width: screen.size.width, room: 200) } }
                        choices()
                    }
                }
            }
        }
        .foregroundStyle(Theme.ink)
        .fontDesign(.serif)
        .background(Theme.field.ignoresSafeArea())
    }

    /// In the middle when there is room, and scrolling when there isn't.
    private func page(@ViewBuilder _ content: () -> some View) -> some View {
        let content = VStack(alignment: .leading, spacing: 32, content: content).padding(.vertical, 16)
        return GeometryReader { space in
            ScrollView { content.frame(minHeight: space.size.height) }
                .scrollBounceBehavior(.basedOnSize)
        }
    }

    private func score(margin: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("\(correct) of \(level.questionCount)")
                .font(.system(size: 64, weight: .medium, design: .serif)).tracking(-1.5)
                .accessibilityLabel("\(correct) of \(level.questionCount) right")
                .accessibilityAddTraits(.isHeader)
            Text(message).font(.title3).foregroundStyle(Theme.fieldSoft)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, margin)
    }

    /// `room` is the height to share between the staffs.
    private func melody(margin: CGFloat, width: CGFloat, room: CGFloat) -> some View {
        let (lines, height) = lines(margin: margin, width: width, room: room)
        return VStack(alignment: .leading, spacing: 10) {
            Text("the melody you read").font(.subheadline).foregroundStyle(Theme.fieldSoft)
                .padding(.horizontal, margin)
            ForEach(lines.indices, id: \.self) { index in
                lines[index].frame(height: height)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenMelody)
    }

    /// What to do next, always in reach. The lesson is offered when it would help: after a level that wasn't passed.
    private func choices(isShort: Bool = false) -> some View {
        // On a phone on its side the quiet ones share a row, to leave the text its room.
        VStack(spacing: isShort ? 4 : 10) {
            if !passed {
                Button("try again", action: retry).buttonStyle(MainButtonStyle())
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: isShort ? 12 : 24) { lessonButton; menuButton }
                    VStack(spacing: 0) { lessonButton; menuButton }
                }
            } else if next != nil {
                Button("next level", action: openNext).buttonStyle(MainButtonStyle())
                menuButton
            } else {
                Button("back to the menu", action: openMenu).buttonStyle(MainButtonStyle())
            }
        }
        .buttonStyle(.plain)
        .font((isShort ? Font.subheadline : .body).weight(.medium))
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, isShort ? 20 : 24).padding(.top, 8).padding(.bottom, isShort ? 0 : 10)
    }

    private var lessonButton: some View { quiet("back to the lesson", action: back) }
    private var menuButton: some View { quiet("back to the menu", action: openMenu) }

    private func quiet(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).foregroundStyle(Theme.accent)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
    }

    private var message: String {
        if !passed { return "\(level.passCount) \(next == nil ? "is enough to pass" : "opens the next level"). the open notes are the ones to look at again." }
        let learned = level.newLandmarks.isEmpty ? "" : "you learned \(level.id == 1 ? "your first landmark" : level.newLandmarks.count == 1 ? "a landmark" : "two landmarks"), \(Landmark.list(level.newLandmarks, naming)). "
        guard let next else { return "that was the last level. you can read the full staff." }
        return "\(learned)level \(next.id) is open: \(next.title(naming))."
    }

    /// Two lines, or more when the notes would touch: with both clefs, each change of clef takes room too.
    private func lines(margin: CGFloat, width: CGFloat, room: CGFloat) -> (lines: [StaffLine], height: CGFloat) {
        var count = 2
        while true {
            let height = min(max(room / CGFloat(count), 76), 150)
            let lines = (0..<count).map { index in
                let part = notes[notes.count * index / count..<notes.count * (index + 1) / count]
                return StaffLine(notes: part.map(\.note), clef: level.displayClef, marks: part.map { $0.isRight == true }, margin: margin)
            }
            if count >= notes.count || lines.allSatisfy({ $0.fits(CGSize(width: width, height: height)) }) { return (lines, height) }
            count += 1
        }
    }

    private var spokenMelody: String {
        "the notes you read: " + notes.map { "\($0.note.name(naming))\($0.isRight == true ? "" : ", missed")" }.joined(separator: ", ")
    }
}
