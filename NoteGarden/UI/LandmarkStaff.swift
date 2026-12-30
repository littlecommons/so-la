import SwiftUI

/// Landmarks on one large staff, each with its name. Only the staffs they need are drawn.
struct LandmarkMap: View {
    let naming: Naming
    var landmarks = Landmark.allCases
    /// These stand out: a ring around the note and the word "new".
    var new: [Landmark] = []
    /// The height of one step, from a line to the space next to it.
    var step: CGFloat = 16
    @ScaledMetric(relativeTo: .title3) private var scale = 1.0
    @ScaledMetric(relativeTo: .title3) private var textSize = 20
    @Environment(\.staffScale) private var staffScale

    private var needsBass: Bool { landmarks.contains { $0.note.staffIndex < Landmark.middle.note.staffIndex } }
    private var needsTreble: Bool { !needsBass || landmarks.contains { $0.note.staffIndex > Landmark.middle.note.staffIndex } }
    /// A ring needs one step more, here and at the top.
    private var lowest: Int { landmarks.map { $0.note.staffIndex - (new.contains($0) ? 1 : 0) }.reduce(needsBass ? 18 : 27, min) }
    private var highest: Int { landmarks.map { $0.note.staffIndex + (new.contains($0) ? 1 : 0) }.reduce(needsTreble ? 41 : 27, max) }
    /// With one and a half steps to spare at each end.
    private var steps: CGFloat { CGFloat(highest - lowest + 3) }

    var body: some View {
        Canvas { context, size in
            let step = size.height / steps
            let space = step * 2
            // Both staffs share the same steps.
            func y(_ staffIndex: Int) -> CGFloat { size.height - CGFloat(staffIndex - lowest) * step - step * 1.5 }
            let treble = StaffGrid(space: space, bottom: y(30))
            let bass = StaffGrid(space: space, bottom: y(18))
            let margin = max((size.width - 592) / 2, 24)
            let noteX = margin + space * 4.6
            let end = noteX + space * 1.5
            if needsTreble {
                context.staffLines(treble, from: 0, to: end)
                context.clef(.treble, at: margin, treble)
            }
            if needsBass {
                context.staffLines(bass, from: 0, to: end)
                context.clef(.bass, at: margin, bass)
            }
            let nameX = end + space * 0.5
            func font(_ size: CGFloat, isNew: Bool) -> Font { .system(size: size, weight: isNew ? .bold : .medium, design: .serif) }
            // As large as the text setting asks for, as long as every name fits.
            let wanted = min(textSize * max(staffScale, 1), step * 2.6)
            let widest = landmarks.map { landmark in
                let isNew = new.contains(landmark)
                let name = context.resolve(Text(landmark.label(naming)).font(font(wanted, isNew: isNew))).measure(in: CGSize(width: 1000, height: 200))
                return name.width + (isNew ? wanted * 2.6 + 12 : 0)
            }.max() ?? 1
            let nameSize = wanted * min(1, (size.width - nameX - 12) / widest)
            for landmark in landmarks {
                let isNew = new.contains(landmark)
                let clef = clef(of: landmark)
                let height = y(landmark.note.staffIndex)
                context.note(landmark.note, clef: clef, at: noteX, clef == .treble ? treble : bass, filled: true, color: Theme.accent)
                if isNew {
                    let ring = CGSize(width: space * (Notehead.ratio + 0.75), height: space * 1.7)
                    context.stroke(Notehead().path(in: CGRect(x: noteX - ring.width / 2, y: height - ring.height / 2, width: ring.width, height: ring.height)),
                                   with: .color(Theme.accent), lineWidth: max(space * 0.1, 1.5))
                }
                let label = context.resolve(Text(landmark.label(naming))
                    .font(font(nameSize, isNew: isNew)).foregroundStyle(Theme.ink))
                let start = CGPoint(x: nameX, y: height)
                context.draw(label, at: start, anchor: .leading)
                if isNew {
                    let tag = context.resolve(Text("new").font(.system(size: nameSize * 0.75, weight: .semibold, design: .serif))
                        .foregroundStyle(Theme.paper))
                    let tagSize = tag.measure(in: size)
                    let x = start.x + label.measure(in: size).width + 12
                    context.fill(Capsule().path(in: CGRect(x: x, y: height - tagSize.height / 2 - 1, width: tagSize.width + 16, height: tagSize.height + 2)),
                                 with: .color(Theme.accent))
                    context.draw(tag, at: CGPoint(x: x + 8, y: height), anchor: .leading)
                }
            }
        }
        .frame(height: steps * step * min(scale, 1.3) * staffScale)
        .padding(.vertical, 12)
        .background(Theme.field)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
    }

    /// Middle C belongs to both staffs. It goes with the treble one when that is there.
    private func clef(of landmark: Landmark) -> Clef {
        landmark.note.staffIndex >= Landmark.middle.note.staffIndex && needsTreble ? .treble : .bass
    }

    private var spoken: String {
        "landmark notes, from high to low: " + landmarks.map { landmark in
            guard new.contains(landmark) else { return landmark.label(naming) }
            return "new, \(landmark.label(naming)), \(landmark.note.place(in: clef(of: landmark)))"
        }.joined(separator: ", ")
    }
}

/// Notes side by side, with an arrow for each step from one to the next and a name under each.
struct StepStaff: View {
    enum Look { case landmark, new, plain, quiet }
    struct Item {
        let note: Note
        let look: Look
        let name: String
        var detail = ""
        let spoken: String
    }

    let items: [Item]
    let clef: Clef
    /// Which way to step between each note and the one after it: 1 is to the right and -1 to the left.
    let hops: [Int]
    @ScaledMetric(relativeTo: .headline) private var height = 210
    @ScaledMetric(relativeTo: .headline) private var scaledName = 17
    @ScaledMetric(relativeTo: .footnote) private var scaledDetail = 13
    @Environment(\.staffScale) private var staffScale

    private var nameSize: CGFloat { scaledName * max(staffScale, 1) }
    private var detailSize: CGFloat { scaledDetail * max(staffScale, 1) }

    private var hasSigns: Bool { items.contains { $0.note.accidental != 0 } }
    private var hasDetails: Bool { items.contains { !$0.detail.isEmpty } }

    private func grid(_ height: CGFloat) -> StaffGrid {
        var range = StaffRange(notes: items.map(\.note)) { _ in clef }
        // Room for the arrow over the highest note.
        range.highest = max(range.highest, (items.map { $0.note.step(in: clef) }.max() ?? 0) + 2)
        return StaffGrid(range: range, clef: clef, height: height - nameSize * 1.6 - (hasDetails ? detailSize * 1.5 : 0),
                         largest: (hasSigns ? 17 : 21) * staffScale)
    }

    var body: some View {
        Canvas { context, size in
            let grid = grid(size.height)
            let width = min(size.width, 640)
            let start = (size.width - width) / 2 + 24
            // A sharp or flat takes room in front of its note.
            let clefRoom = grid.space * (hasSigns ? 4 : 3.2)
            let gap = (width - 40 - clefRoom) / CGFloat(max(items.count, 1))
            func point(_ index: Int) -> CGPoint {
                CGPoint(x: start + clefRoom + gap * (CGFloat(index) + 0.5), y: grid.y(items[index].note.step(in: clef)))
            }
            // One size for all of them, small enough that none runs into the next.
            func fit(_ words: [String], _ size: CGFloat) -> CGFloat {
                let widest = words.map { word in
                    context.resolve(Text(notes: word, size: size).font(.system(size: size, weight: .semibold, design: .serif)))
                        .measure(in: CGSize(width: 1000, height: 200)).width
                }.max() ?? 1
                return size * min(1, (gap - 4) / max(widest, 1))
            }
            // Where a landmark's whole name would make every name small, it takes both lines: "treble" over "Sol".
            let isTight = hasDetails && fit(items.map(\.name), nameSize) < nameSize * 0.85
            let lines = items.map { item -> (name: String, detail: String, isSplit: Bool) in
                let words = item.name.split(separator: " ").map(String.init)
                guard isTight, item.look == .landmark, words.count == 2 else { return (item.name, item.detail, false) }
                return (words[0], words[1], true)
            }
            let names = fit(lines.flatMap { $0.isSplit ? [$0.name, $0.detail] : [$0.name] }, nameSize)
            let details = min(fit(lines.filter { !$0.isSplit }.map(\.detail), detailSize), names)
            context.clef(clef, at: start, grid)
            for (index, item) in items.enumerated() {
                let isQuiet = item.look == .quiet
                var layer = context
                layer.opacity = isQuiet ? 0.5 : 1
                layer.note(item.note, clef: clef, at: point(index).x, grid, filled: item.look != .new,
                           color: item.look == .landmark ? Theme.accent : Theme.ink)
                func write(_ text: String, size: CGFloat, weight: Font.Weight, color: Color, y: CGFloat) {
                    guard !text.isEmpty else { return }
                    context.draw(Text(notes: text, size: size).font(.system(size: size, weight: weight, design: .serif)).foregroundStyle(color),
                                 at: CGPoint(x: point(index).x, y: y))
                }
                let detailRoom = hasDetails ? detailSize * 1.5 : 0
                let line = lines[index]
                write(line.name, size: names, weight: isQuiet ? .regular : .semibold,
                      color: item.look == .landmark ? Theme.accent : isQuiet ? Theme.fieldSoft : Theme.ink, y: size.height - detailRoom - nameSize * 0.7)
                write(line.detail, size: line.isSplit ? names : details, weight: line.isSplit ? .semibold : .regular,
                      color: line.isSplit ? Theme.accent : Theme.fieldSoft, y: size.height - detailSize * 0.7)
            }
            for (index, way) in hops.enumerated() where way != 0 && index + 1 < items.count {
                var layer = context
                layer.opacity = items[index].look == .quiet || items[index + 1].look == .quiet ? 0.5 : 1
                layer.hop(from: point(way > 0 ? index : index + 1), to: point(way > 0 ? index + 1 : index), space: grid.space)
            }
        }
        // The lines run on to the edge of the screen, also past a camera at the side.
        .background {
            Canvas { context, size in context.staffLines(grid(size.height), from: 0, to: size.width) }
                .ignoresSafeArea(edges: .horizontal)
        }
        .frame(height: min(height, 330) * (hasDetails ? 1 : 0.85) * staffScale)
        .padding(.vertical, hasDetails ? 14 : 8)
        .background(Theme.field)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(items.map(\.spoken).joined(separator: ". "))
    }
}

extension StepStaff {
    /// Notes from a lesson: landmarks filled in, and the others open, counted from the nearest one.
    init(notes: [Note], clef: Clef, landmarks: [Landmark], naming: Naming, namesOnly: Bool = false) {
        let counts = notes.map { Landmark.nearest(to: $0, in: clef, from: landmarks) }
        items = zip(notes, counts).map { note, count in
            let place = note.place(in: clef)
            if let count, count.steps == 0, note.accidental != 0 {
                return Item(note: note, look: .new, name: note.name(naming), detail: "same",
                            spoken: "\(note.name(naming)), in the same place as \(count.landmark.label(naming))")
            }
            guard let count, count.steps != 0 else {
                let name = count?.landmark.label(naming) ?? note.name(naming)
                return Item(note: note, look: .landmark, name: namesOnly ? note.name(naming) : name, detail: namesOnly ? "" : "landmark", spoken: "\(name), a landmark, \(place)")
            }
            return Item(note: note, look: .new, name: note.name(naming),
                        detail: namesOnly ? "" : "\(abs(count.steps)) \(count.steps > 0 ? "up" : "down")",
                        spoken: "\(note.name(naming)), \(count.words(naming)), \(place)")
        }
        self.clef = clef
        hops = zip(counts, counts.dropFirst()).map { left, right in
            // The arrows lead away from each landmark, and stop where counting from the next one is shorter.
            if let right, right.steps > 0 { return 1 }
            if let left, left.steps < 0 { return -1 }
            return 0
        }
    }

    /// From middle C to the next C, in order. The first `strong` stand out.
    init(orderIn naming: Naming, strong: Int) {
        let first = Landmark.middle.note.staffIndex
        items = (first...first + 7).map { index in
            let note = Note(staffIndex: index)
            return Item(note: note, look: index - first < strong ? .plain : .quiet, name: note.name(naming),
                        spoken: "\(note.name(naming)), \(note.place(in: .treble))")
        }
        clef = .treble
        hops = Array(repeating: 1, count: 7)
    }
}

extension GraphicsContext {
    /// An arrow that jumps from one note to the next.
    func hop(from start: CGPoint, to end: CGPoint, space: CGFloat, color: Color = Theme.accent) {
        let way: CGFloat = end.x > start.x ? 1 : -1
        let from = CGPoint(x: start.x + way * space * 0.25, y: start.y - space * 0.8)
        let to = CGPoint(x: end.x - way * space * 0.25, y: end.y - space * 0.85)
        let top = CGPoint(x: (from.x + to.x) / 2, y: min(from.y, to.y) - space * 1.05)
        let line = max(space * 0.1, 1.5)
        var path = Path()
        path.move(to: from)
        path.addQuadCurve(to: to, control: top)
        let angle = atan2(to.y - top.y, to.x - top.x), size = max(space * 0.38, 5)
        for side in [-1.0, 1.0] {
            path.move(to: to)
            path.addLine(to: CGPoint(x: to.x - cos(angle + side * 0.6) * size, y: to.y - sin(angle + side * 0.6) * size))
        }
        stroke(path, with: .color(color), style: StrokeStyle(lineWidth: line, lineCap: .round, lineJoin: .round))
    }
}
