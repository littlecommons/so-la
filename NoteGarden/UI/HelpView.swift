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
            Text("the order of the notes").font(.title2.weight(.medium)).accessibilityAddTraits(.isHeader).column()
            NoteOrder(naming: naming)
        } foot: {
        }
        .paperPage("help")
    }
}

/// The nine landmarks on one large staff, and how to count from them.
struct LandmarkMethodView: View {
    let naming: Naming

    var body: some View {
        VStack(alignment: .leading, spacing: 26) {
            LandmarkMap(naming: naming)

            VStack(alignment: .leading, spacing: 12) {
                Text("how to read it").font(.title2.weight(.medium)).accessibilityAddTraits(.isHeader)
                Text("the upper staff uses the treble clef and the lower staff uses the bass clef. each move to the next line or space is one letter or syllable. the small lines outside the staff are ledger lines.")
                Text("\(Landmark.middle.note.name(naming))4 sits between the staffs. octave numbers change at each \(Landmark.middle.note.name(naming)).")
            }
            .column()
        }
    }
}
