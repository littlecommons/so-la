import SwiftUI

/// The practice screen, for levels and free play. The staff runs from edge to edge and the notes already
/// read move left along it, so a round leaves a melody behind.
struct ReadingPage<Header: View, Resting: View>: View {
    let question: Question
    let notes: [ReadNote]
    let range: StaffRange
    let naming: Naming
    /// What the hints may count from.
    var landmarks = Landmark.allCases
    /// The choice that was tapped.
    let selected: String?
    /// Nil until the question is answered.
    let isRight: Bool?
    /// Nil for multiple choice.
    var typed: Binding<String>?
    let nextTitle: String
    let answer: (String, String?) -> Void
    let next: () -> Void
    @ViewBuilder let header: Header
    /// What sits where the next button will be, before there is an answer.
    @ViewBuilder let resting: Resting

    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var isTyping: Bool
    @AccessibilityFocusState private var isStaffFocused: Bool

    /// The staff's share of the width when it is beside the answers.
    private var staffShare: CGFloat { 0.54 }

    var body: some View {
        GeometryReader { screen in
            let layout = ScreenLayout(screen, isLargeText: typeSize.isAccessibilitySize)
            if typeSize.isAccessibilitySize {
                ScrollView {
                    VStack(spacing: 20) {
                        header.padding(.horizontal, 24)
                        staff(layout).frame(height: max(screen.size.height * 0.34, 200))
                        controls(layout)
                    }
                    .padding(.bottom, 16)
                }
            } else {
                TwoParts(layout: layout, share: staffShare) {
                    VStack(spacing: 0) {
                        header.padding(.horizontal, layout.margin)
                        staff(layout)
                    }
                } second: {
                    controls(layout)
                        .frame(maxHeight: layout.style == .beside || layout.foldDown != nil ? .infinity : nil)
                }
            }
        }
        .foregroundStyle(Theme.ink)
        .fontDesign(.serif)
        .background(Theme.field.ignoresSafeArea())
        #if os(iOS)
        .sensoryFeedback(trigger: isRight) { _, isRight in
            isRight.map { $0 ? .success : .warning }
        }
        #endif
    }

    private func staff(_ layout: ScreenLayout) -> some View {
        ScoreStaff(notes: notes, range: range, margin: layout.margin, count: missedCount, naming: naming, position: Double(question.id(in: notes)))
            .animation(reduceMotion ? nil : .smooth(duration: 0.45), value: question.id(in: notes))
            .ignoresSafeArea(edges: .horizontal)
            .accessibilityElement()
            .accessibilityLabel(question.note.spokenPlace(in: question.clef))
            .accessibilityFocused($isStaffFocused)
    }

    /// Half a screen has less to give away than a whole one.
    private func controlsMargin(_ layout: ScreenLayout) -> CGFloat {
        layout.style == .beside ? min(layout.margin, 24) : layout.margin
    }

    private func controls(_ layout: ScreenLayout) -> some View {
        VStack(spacing: layout.style == .beside ? 10 : 18) {
            caption
            if let typed { typing(typed) } else { choices(layout) }
            ZStack {
                if isRight == nil {
                    resting.font(.subheadline).foregroundStyle(Theme.fieldSoft).multilineTextAlignment(.center)
                } else {
                    Button(nextTitle) {
                        next()
                        isStaffFocused = true
                    }
                    .buttonStyle(MainButtonStyle())
                    .keyboardShortcut(.return, modifiers: [])
                }
            }
            .frame(maxWidth: .infinity, minHeight: 56)
        }
        .padding(.horizontal, controlsMargin(layout))
        .padding(.bottom, 12)
        .frame(maxWidth: 860)
        .frame(maxWidth: .infinity)
    }

    /// The question, then what the note was and how to find it.
    private var caption: some View {
        VStack(spacing: 3) {
            if let isRight {
                Text(notes: isRight ? "yes, \(name)." : "this one is \(name).", size: 22).font(.title2.weight(.medium))
                Text(explanation).font(.subheadline).foregroundStyle(Theme.fieldSoft)
            } else {
                Text("what note is this?").font(.title2.weight(.medium))
                Text("\(question.clef.title) clef").font(.subheadline).foregroundStyle(Theme.fieldSoft)
            }
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    /// After a miss, the staff shows how to count to the note.
    private var missedCount: Landmark.Count? {
        guard isRight == false, let count = Landmark.nearest(to: question.note, in: question.clef, from: landmarks),
              (1...4).contains(abs(count.steps)) else { return nil }
        return count
    }

    private var name: String { "\(question.note.name(naming))\(question.note.octave)" }

    private var explanation: String {
        let place = question.note.place(in: question.clef)
        guard let hint = Landmark.hint(for: question.note, in: question.clef, naming: naming, from: landmarks) else { return "\(place)." }
        return "\(place), \(hint)."
    }

    private func choices(_ layout: ScreenLayout) -> some View {
        let perRow = typeSize.isAccessibilitySize ? 1
            : question.choices.count == 4 && !(layout.isWide && layout.style == .stacked) ? 2 : question.choices.count
        let rows = stride(from: 0, to: question.choices.count, by: perRow).map {
            Array(question.choices[$0..<min($0 + perRow, question.choices.count)])
        }
        // Three in a row have to shrink a little on a phone.
        let room = min(layout.controlsWidth(share: staffShare), 860) - controlsMargin(layout) * 2 - CGFloat(perRow - 1) * 12
        return VStack(spacing: layout.style == .beside ? 8 : 12) {
            ForEach(rows.indices, id: \.self) { row in
                HStack(spacing: 12) {
                    ForEach(rows[row], id: \.answerID) { choice in
                        AnswerHead(name: choice.name(naming), mark: mark(for: choice), widest: room / CGFloat(perRow)) {
                            answer(choice.name(naming), choice.answerID)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .disabled(isRight != nil)
    }

    private func mark(for choice: Note) -> AnswerHead.Mark {
        guard isRight != nil else { return .open }
        if choice.answerID == question.note.answerID { return .right }
        return choice.answerID == selected ? .wrong : .passed
    }

    private func typing(_ text: Binding<String>) -> some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                TextField("your answer", text: text)
                    .font(.title2)
                    #if os(iOS)
                    .textInputAutocapitalization(.characters)
                    .submitLabel(.done)
                    #endif
                    .autocorrectionDisabled()
                    .focused($isTyping)
                    .onSubmit { check(text.wrappedValue) }
                    .disabled(isRight != nil)
                Button("check") { check(text.wrappedValue) }
                    .fontWeight(.medium)
                    .foregroundStyle(Theme.accent)
                    .frame(minWidth: 44, minHeight: 44)
                    .disabled(isRight != nil || text.wrappedValue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
            .padding(.horizontal, 24).padding(.vertical, 10)
            .background(Theme.head, in: Capsule())
            .frame(maxWidth: 420)
            Text(naming == .letters ? "the name only, such as C, F# or Bb" : "fixed Do, such as Do, Fa# or Sib. So and Ti work too")
                .font(.footnote).foregroundStyle(Theme.fieldSoft)
                .multilineTextAlignment(.center)
        }
    }

    private func check(_ text: String) {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        isTyping = false
        answer(text, nil)
    }
}

private extension Question {
    /// The note being asked is always the last one on the staff.
    func id(in notes: [ReadNote]) -> Int { notes.last?.id ?? 0 }
}

/// An answer, in the shape of a note. It fills in when it is right.
struct AnswerHead: View {
    enum Mark { case open, right, wrong, passed }
    let name: String
    let mark: Mark
    let widest: CGFloat
    let choose: () -> Void
    @ScaledMetric(relativeTo: .title) private var height = 78

    var body: some View {
        Button(action: choose) {
            HStack(spacing: 6) {
                Text(notes: name, size: 28).font(.title.weight(.medium))
                if mark == .right { Image(systemName: "checkmark").font(.body.weight(.semibold)) }
                if mark == .wrong { Image(systemName: "xmark").font(.body.weight(.semibold)) }
            }
            .foregroundStyle(mark == .right ? Theme.paper : Theme.ink)
            .lineLimit(1).minimumScaleFactor(0.6)
            .frame(width: min(height * 1.5, widest), height: min(height, widest / 1.5))
            .background {
                switch mark {
                case .open: Notehead().fill(Theme.head)
                case .right: Notehead().fill(Theme.accent)
                case .wrong: Notehead().stroke(Theme.ink, lineWidth: 2.5)
                case .passed: Notehead().fill(Theme.head.opacity(0.35))
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(HeadStyle())
        .accessibilityLabel(name)
        .accessibilityValue(mark == .right ? "right answer" : mark == .wrong ? "your answer, not right" : "")
    }

    private struct HeadStyle: ButtonStyle {
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        func makeBody(configuration: Configuration) -> some View {
            configuration.label
                .scaleEffect(configuration.isPressed && !reduceMotion ? 0.94 : 1)
                .opacity(configuration.isPressed ? 0.8 : 1)
                .animation(.snappy(duration: 0.15), value: configuration.isPressed)
        }
    }
}

/// The large staff. `position` is the note in the middle of attention; it animates as notes move along.
private struct ScoreStaff: View, Animatable {
    let notes: [ReadNote]
    let range: StaffRange
    let margin: CGFloat
    /// The way to the last note, shown in place of the melody.
    let count: Landmark.Count?
    let naming: Naming
    var position: Double

    nonisolated var animatableData: Double {
        get { position }
        set { position = newValue }
    }

    var body: some View {
        Canvas { context, size in
            guard let current = notes.last else { return }
            let clef = current.clef
            let largest = min(size.width * 0.088, 76)
            var grid = StaffGrid(range: range, clef: clef, height: size.height, largest: largest)
            // Very wide practice ranges would shrink the staff to nothing, so then it fits one note at a time.
            if grid.space < 13 {
                grid = StaffGrid(range: StaffRange(notes: [current.note]) { _ in clef }, clef: clef, height: size.height, largest: largest)
            }
            context.staffLines(grid, from: 0, to: size.width)
            let clefEnd = margin + (clef == .bass ? MusicSign.bass : .treble).width * grid.space
            context.clef(clef, at: margin, grid)

            let center = max(size.width * 0.74, clefEnd + grid.space * 2.6)
            if let count { draw(count, to: current.note, clef: clef, from: clefEnd, center: center, grid, in: context, size) }
            for item in (count == nil ? notes.suffix(24) : notes.suffix(1)).reversed() {
                // A melody only makes sense in one clef, so older notes in the other one are left out.
                guard item.clef == clef else { break }
                let x = center + (Double(item.id) - position) * grid.space * 3.4
                let isCurrent = item.id == current.id
                // Notes fade out as they reach the clef.
                let left = x - grid.space * (item.note.accidental == 0 ? 0.7 : 2.1)
                let room = isCurrent ? 1 : (left - clefEnd) / grid.space
                guard room > 0 else { break }
                var layer = context
                layer.opacity = min(room, 1) * (isCurrent ? 1 - min(abs(Double(item.id) - position), 1) : 0.45)
                layer.note(item.note, clef: clef, at: x, grid, filled: item.isRight == true,
                           color: isCurrent && item.isRight == true ? Theme.accent : Theme.ink)
            }
        }
    }
    /// The landmark, a small note for each step, and an arrow from each to the next.
    private func draw(_ count: Landmark.Count, to note: Note, clef: Clef, from clefEnd: CGFloat, center: CGFloat,
                      _ grid: StaffGrid, in context: GraphicsContext, _ size: CGSize) {
        let path = count.path
        let last = path.count - 1
        let room = center - clefEnd - grid.space * (note.accidental == 0 ? 1 : 1.6)
        let gap = min(grid.space * 2.3, room / CGFloat(last))
        func point(_ index: Int) -> CGPoint {
            CGPoint(x: center - gap * CGFloat(last - index), y: grid.y(path[index].step(in: clef)))
        }
        for index in 0..<last {
            context.note(path[index], clef: clef, at: point(index).x, grid, filled: true, scale: index == 0 ? 1 : 0.45, color: Theme.accent)
            context.hop(from: point(index), to: point(index + 1), space: grid.space)
        }
        for index in path.indices {
            let words = index == 0 ? [count.landmark.title, path[0].name(naming)] : [index == last ? note.name(naming) : path[index].name(naming)]
            let textSize = min(max(grid.space * 0.5, 13), 26)
            let font = Font.system(size: textSize, weight: index == 0 || index == last ? .bold : .medium, design: .serif)
            // Below the note, and never off the bottom.
            let top = min(point(index).y + grid.space * 0.75, size.height - textSize * 1.25 * CGFloat(words.count))
            for (line, word) in words.enumerated() {
                let text = context.resolve(Text(notes: word, size: textSize).font(font).foregroundStyle(index == 0 ? Theme.accent : Theme.ink))
                let box = text.measure(in: size)
                let middle = CGPoint(x: point(index).x, y: top + textSize * 1.15 * (CGFloat(line) + 0.5))
                // The staff lines stop behind a name, so it stays easy to read.
                context.fill(Path(CGRect(x: middle.x - box.width / 2 - 2, y: middle.y - textSize * 0.55, width: box.width + 4, height: textSize * 1.1)),
                             with: .color(Theme.field))
                context.draw(text, at: middle)
            }
        }
    }
}
