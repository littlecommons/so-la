import SwiftUI

struct StatsView: View {
    let stats: PracticeStats
    let progress: LevelProgress

    var body: some View {
        Spread(spacing: 40) {
            Group {
                VStack(alignment: .leading, spacing: 4) {
                    Text(stats.attempts == 0 ? "nothing yet" : "\(stats.accuracy)%")
                        .font(.system(size: 72, weight: .medium, design: .serif)).tracking(-2)
                        .lineLimit(1).minimumScaleFactor(0.6)
                        .accessibilityLabel(stats.attempts == 0 ? "nothing yet" : "\(stats.accuracy) percent right")
                        .accessibilityAddTraits(.isHeader)
                    Text(stats.attempts == 0 ? "your progress shows up here after your first answer."
                         : "\(stats.correct) of \(stats.attempts) notes read right, in levels and free play.")
                        .font(.title3).foregroundStyle(Theme.soft)
                }

                VStack(alignment: .leading, spacing: 14) {
                    heading("levels")
                    ProgressHeads(marks: Level.all.map { progress.isComplete($0) ? true : nil }, count: Level.all.count)
                        .accessibilityHidden(true)
                    Text("\(progress.completedCount) of \(Level.all.count) done").foregroundStyle(Theme.soft)
                }
            }
            .column()
        } second: {
            Group {
                VStack(alignment: .leading, spacing: 18) {
                    heading("by clef")
                    ClefRow(clef: .treble, value: stats.treble)
                    ClefRow(clef: .bass, value: stats.bass)
                }

                VStack(alignment: .leading, spacing: 12) {
                    heading("practice")
                    LabeledContent("longest run of right answers", value: "\(stats.bestStreak)")
                    Divider().overlay(Theme.rule)
                    LabeledContent("sessions", value: "\(stats.sessions)")
                }

                Text("stats stay on this device.").font(.subheadline).foregroundStyle(Theme.soft)
            }
            .column()
        } foot: {
        }
        .paperPage("stats")
    }

    private func heading(_ name: String) -> some View {
        Text(name).font(.title2.weight(.medium)).accessibilityAddTraits(.isHeader)
    }
}

/// How much of the staff is read in one clef: the five lines darken as far as the accuracy goes.
private struct ClefRow: View {
    let clef: Clef
    let value: ClefPerformance

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Canvas { context, size in
                let grid = StaffGrid(range: StaffRange(), clef: clef, height: size.height, largest: 11)
                context.staffLines(grid, from: 0, to: size.width, color: Theme.soft.opacity(0.55))
                context.clef(clef, at: 4, grid)
                let start = grid.space * 3.2
                let end = start + (size.width - start) * CGFloat(value.accuracy) / 100
                guard value.accuracy > 0 else { return }
                let bar = CGRect(x: start, y: grid.y(8), width: end - start, height: grid.y(0) - grid.y(8))
                context.fill(Path(bar), with: .color(Theme.field))
                context.staffLines(grid, from: start, to: end, color: Theme.accent)
            }
            .frame(height: 76)
            LabeledContent("\(clef.title) clef") {
                Text(value.attempts == 0 ? "no answers yet" : "\(value.correct) of \(value.attempts), \(value.accuracy)%")
                    .foregroundStyle(Theme.soft)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
