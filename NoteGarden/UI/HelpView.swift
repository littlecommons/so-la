import SwiftUI

struct HelpView: View {
    let naming: Naming

    var body: some View {
        Spread(spacing: 30) {
            VStack(alignment: .leading, spacing: 8) {
                Text("find your way around the staff")
                    .font(.largeTitle.weight(.medium)).accessibilityAddTraits(.isHeader)
                Text("use these landmark notes as anchors. then count each line or space to the note you see.")
                    .font(.title3).foregroundStyle(Theme.soft)
            }
            .column()
        } second: {
            LandmarkMethodView(naming: naming)
        } foot: {
        }
        .paperPage("help")
    }
}

/// The nine landmarks on one large staff, and how to count from them.
struct LandmarkMethodView: View {
    let naming: Naming
    @ScaledMetric(relativeTo: .title3) private var height = 500

    var body: some View {
        VStack(alignment: .leading, spacing: 26) {
            GrandStaff(naming: naming)
                .frame(height: min(height, 820))
                .padding(.vertical, 12)
                .background(Theme.field)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("landmark notes, from high to low: " + Landmark.allCases.map { $0.label(naming) }.joined(separator: ", "))

            VStack(alignment: .leading, spacing: 12) {
                Text("how to read it").font(.title2.weight(.medium)).accessibilityAddTraits(.isHeader)
                Text("the upper staff uses the treble clef and the lower staff uses the bass clef. each move to the next line or space is one letter or syllable. the small lines outside the staff are ledger lines.")
                Text("\(Landmark.middle.note.name(naming))4 sits between the staffs. octave numbers change at each \(Landmark.middle.note.name(naming)).")
            }
            .column()
        }
    }
}

private struct GrandStaff: View {
    let naming: Naming
    @ScaledMetric(relativeTo: .title3) private var textSize = 20

    var body: some View {
        Canvas { context, size in
            // From canyon C to cloud C, with one step to spare at each end. Both staffs share the same steps.
            let step = size.height / 31
            let space = step * 2
            func y(_ staffIndex: Int) -> CGFloat { size.height - CGFloat(staffIndex - 14) * step - step * 1.5 }
            let treble = StaffGrid(space: space, bottom: y(30))
            let bass = StaffGrid(space: space, bottom: y(18))
            let margin = max((size.width - 592) / 2, 24)
            let noteX = margin + space * 4.6
            let end = noteX + space * 1.5
            context.staffLines(treble, from: 0, to: end)
            context.staffLines(bass, from: 0, to: end)
            context.clef(.treble, at: margin, treble)
            context.clef(.bass, at: margin, bass)
            for landmark in Landmark.allCases {
                let clef: Clef = landmark.note.staffIndex >= 28 ? .treble : .bass
                context.note(landmark.note, clef: clef, at: noteX, clef == .treble ? treble : bass, filled: true, color: Theme.accent)
                context.draw(Text(landmark.label(naming)).font(.system(size: min(textSize, step * 2.6), weight: .medium, design: .serif))
                    .foregroundStyle(Theme.ink), at: CGPoint(x: end + space * 0.5, y: y(landmark.note.staffIndex)), anchor: .leading)
            }
        }
    }
}
