import SwiftUI

/// The levels, listed the way songbooks list songs: by their opening bar.
struct LevelsView: View {
    let store: Store
    let open: (Int) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        GeometryReader { screen in
            let layout = ScreenLayout(screen, isLargeText: typeSize.isAccessibilitySize)
            let isDouble = screen.size.width >= 700 && !typeSize.isAccessibilitySize
            // With a fold down the middle, each column keeps to its own side.
            let gutter = layout.foldAcross.map { $0.upperBound - $0.lowerBound + 32 } ?? 48
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("one step at a time").font(.largeTitle.weight(.medium)).accessibilityAddTraits(.isHeader)
                        Text("start with the landmark notes, then build up to both clefs, sharps and flats. 8 out of 10 opens the next level. the last one needs 12 out of 15.")
                            .font(.body).foregroundStyle(Theme.soft)
                            .frame(maxWidth: 560, alignment: .leading)
                    }
                    .padding(.horizontal, isDouble ? 40 : 24)

                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: gutter, alignment: .top), count: isDouble ? 2 : 1), spacing: 36) {
                        ForEach(Level.all) { level in
                            LevelRow(level: level, naming: store.settings.naming, progress: store.progress,
                                     margin: isDouble ? 0 : 24) { open(level.id) }
                        }
                    }
                    .padding(.horizontal, isDouble ? 40 : 0)
                }
                .padding(.vertical, 20)
            }
        }
        .paperPage("levels")
    }
}

private struct LevelRow: View {
    let level: Level
    let naming: Naming
    let progress: LevelProgress
    let margin: CGFloat
    let open: () -> Void

    private var isLocked: Bool { !progress.isUnlocked(level) }
    private var isDone: Bool { progress.isComplete(level) }
    private var isNext: Bool { !isLocked && !isDone }

    var body: some View {
        Button(action: open) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline, spacing: 14) {
                    Text("\(level.id)").font(.title.weight(.medium)).monospacedDigit()
                        .foregroundStyle(isLocked ? Theme.soft : Theme.accent)
                        .frame(minWidth: 34, alignment: .leading)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(level.title(naming)).font(.title3.weight(.medium))
                            .foregroundStyle(isLocked ? Theme.soft : Theme.ink)
                        Text(notes: level.subtitle, size: 15).font(.subheadline).foregroundStyle(Theme.soft)
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 8)
                    if isLocked {
                        Image(systemName: "lock").font(.subheadline).foregroundStyle(Theme.soft)
                    } else if let score = progress.bestScore(for: level) {
                        Text("\(score) of \(level.questionCount)").font(.subheadline).foregroundStyle(Theme.accent)
                    }
                }
                .padding(.horizontal, margin)
                // Locked levels keep an empty staff. The next one is open, and finished ones are filled in.
                StaffLine(notes: isLocked ? [] : level.focus, clef: level.displayClef,
                          marks: level.focus.map { _ in isDone }, margin: margin, largest: 13,
                          color: isLocked ? Theme.soft.opacity(0.6) : Theme.ink)
                    .frame(height: isLocked ? 64 : 104)
                    .padding(.vertical, isNext ? 10 : 0)
                    .background(isNext ? Theme.field : .clear)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(isLocked)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("level \(level.id), \(level.title(naming))")
        .accessibilityValue(status)
        .accessibilityHint(isLocked ? "" : level.subtitle)
        .accessibilityAddTraits(.isButton)
    }

    private var status: String {
        if isLocked { return "locked" }
        guard let score = progress.bestScore(for: level) else { return "open" }
        return "\(isDone ? "done, " : "")best score \(score) of \(level.questionCount)"
    }
}
