import CoreText
import SwiftUI

/// Clefs and signs, taken from the system's music font as shapes so they can be placed by the line they name.
enum MusicSign {
    case treble, bass, sharp, flat

    private var character: String {
        switch self {
        case .treble: "\u{1D11E}"
        case .bass: "\u{1D122}"
        case .sharp: "♯"
        case .flat: "♭"
        }
    }
    /// Height, in spaces between lines.
    var height: CGFloat {
        switch self {
        case .treble: 6.76
        case .bass: 3.36
        case .sharp: 2.7
        case .flat: 2.35
        }
    }
    /// How far down the shape its own line is: G for treble, F for bass, the note for a sharp or flat.
    private var anchor: CGFloat {
        switch self {
        case .treble: 0.626
        case .bass: 0.319
        case .sharp: 0.5
        case .flat: 0.72
        }
    }
    var width: CGFloat { height * outline.box.width / outline.box.height }

    /// The shape with its left edge at `point.x` and its own line at `point.y`.
    func path(at point: CGPoint, space: CGFloat) -> Path {
        let (path, box) = outline
        let scale = height * space / box.height
        return path.applying(CGAffineTransform(a: scale, b: 0, c: 0, d: -scale,
                                               tx: point.x - box.minX * scale,
                                               ty: point.y - height * space * anchor + box.maxY * scale))
    }

    private var outline: (path: Path, box: CGRect) { Self.outlines[self]! }

    private static let outlines: [MusicSign: (path: Path, box: CGRect)] = {
        let font = CTFontCreateWithName("Apple Symbols" as CFString, 1000, nil)
        return Dictionary(uniqueKeysWithValues: [MusicSign.treble, .bass, .sharp, .flat].map { sign in
            let characters = Array(sign.character.utf16)
            var glyphs = [CGGlyph](repeating: 0, count: characters.count)
            CTFontGetGlyphsForCharacters(font, characters, &glyphs, characters.count)
            let path = CTFontCreatePathForGlyph(font, glyphs[0], nil) ?? CGPath(rect: CGRect(x: 0, y: 0, width: 1, height: 1), transform: nil)
            return (sign, (Path(path), path.boundingBoxOfPath))
        })
    }()
}

/// Turns staff steps into points.
struct StaffGrid {
    /// Between two lines.
    let space: CGFloat
    /// Of the bottom line.
    let bottom: CGFloat

    func y(_ step: Int) -> CGFloat { bottom - CGFloat(step) * space / 2 }

    init(space: CGFloat, bottom: CGFloat) {
        self.space = space
        self.bottom = bottom
    }

    /// The largest staff that fits `range` in `height`.
    init(range: StaffRange, clef: Clef, height: CGFloat, largest: CGFloat) {
        // The clef and half a notehead need room too.
        let low = min(CGFloat(range.lowest) - 1.4, clef == .treble ? -3.2 : 0)
        let high = max(CGFloat(range.highest) + 1.4, clef == .treble ? 10.6 : 8.4)
        space = min(largest, height / (high - low) * 2)
        bottom = height / 2 + (high + low) / 4 * space
    }
}

extension GraphicsContext {
    func staffLines(_ grid: StaffGrid, from start: CGFloat, to end: CGFloat, color: Color = Theme.ink) {
        var lines = Path()
        for step in stride(from: 0, through: 8, by: 2) {
            lines.move(to: CGPoint(x: start, y: grid.y(step)))
            lines.addLine(to: CGPoint(x: end, y: grid.y(step)))
        }
        stroke(lines, with: .color(color.opacity(0.62)), lineWidth: min(max(grid.space * 0.055, 1), 2.5))
    }

    func clef(_ clef: Clef, at x: CGFloat, _ grid: StaffGrid, color: Color = Theme.ink) {
        let sign = clef == .bass ? MusicSign.bass : .treble
        fill(sign.path(at: CGPoint(x: x, y: grid.y(clef == .bass ? 6 : 2)), space: grid.space), with: .color(color))
    }

    /// A note with its ledger lines and sign. Open until it has been read.
    func note(_ note: Note, clef: Clef, at x: CGFloat, _ grid: StaffGrid, filled: Bool, scale: CGFloat = 1, color: Color = Theme.ink) {
        let y = grid.y(note.step(in: clef))
        let size = CGSize(width: grid.space * Notehead.ratio * scale, height: grid.space * scale)
        var ledgers = Path()
        for step in note.ledgerSteps(in: clef) {
            ledgers.move(to: CGPoint(x: x - size.width * 0.85, y: grid.y(step)))
            ledgers.addLine(to: CGPoint(x: x + size.width * 0.85, y: grid.y(step)))
        }
        stroke(ledgers, with: .color(color), lineWidth: min(max(grid.space * 0.075, 1.2), 3))

        let box = CGRect(x: x - size.width / 2, y: y - size.height / 2, width: size.width, height: size.height)
        if filled {
            fill(Notehead().path(in: box), with: .color(color))
        } else {
            let line = max(grid.space * 0.15, 1.5)
            stroke(Notehead().path(in: box.insetBy(dx: line / 2, dy: line / 2)), with: .color(color), lineWidth: line)
        }
        if note.accidental != 0 {
            let sign = note.accidental == 1 ? MusicSign.sharp : .flat
            let left = x - size.width / 2 - (sign.width + 0.3) * grid.space
            fill(sign.path(at: CGPoint(x: left, y: y), space: grid.space), with: .color(color))
        }
    }
}

/// A short staff with a few notes side by side, for lessons and the list of levels.
struct StaffLine: View {
    let notes: [Note]
    let clef: (Note) -> Clef
    /// Whether each note is filled in. All of them are when this is empty.
    var marks: [Bool] = []
    /// Room beside the notes. The lines always run the full width.
    var margin: CGFloat = 0
    var largest: CGFloat = 18
    var color = Theme.ink

    /// The room for a run's clef, in spaces between lines. A sharp or flat right after it needs a little more.
    private static func clefRoom(_ run: Run) -> CGFloat { run.notes.first?.accidental == 0 ? 3.4 : 4.4 }

    /// Whether the notes have room side by side, with their signs and every new clef.
    func fits(_ size: CGSize) -> Bool {
        let runs = runs
        let signs = notes.filter { $0.accidental != 0 }.map { $0.accidental == 1 ? MusicSign.sharp.width : MusicSign.flat.width }
        // Two notes with ledger lines, or one with a sign beside another.
        let least = max(Notehead.ratio * 1.7, (signs.max() ?? 0) + 0.3 + Notehead.ratio) + 0.2
        let needed = runs.map(Self.clefRoom).reduce(0, +) + least * CGFloat(notes.count)
        return needed * grid(runs, height: size.height).space <= size.width - margin * 2
    }

    private typealias Run = (clef: Clef, notes: [Note])

    /// Where the clef changes, a new one is drawn, so each run of notes shares a staff.
    private var runs: [Run] {
        notes.reduce(into: []) { runs, note in
            let clef = clef(note)
            if runs.last?.clef == clef { runs[runs.count - 1].notes.append(note) } else { runs.append((clef, [note])) }
        }
    }

    private func grid(_ runs: [Run], height: CGFloat) -> StaffGrid {
        var range = StaffRange()
        for run in runs {
            let part = StaffRange(notes: run.notes) { _ in run.clef }
            range.lowest = min(range.lowest, part.lowest)
            range.highest = max(range.highest, part.highest)
        }
        return StaffGrid(range: range, clef: runs.contains { $0.clef == .treble } ? .treble : .bass,
                         height: height, largest: largest)
    }

    var body: some View {
        let runs = runs
        Canvas { context, size in
            let grid = grid(runs, height: size.height)
            let clefs = runs.map(Self.clefRoom).reduce(0, +) * grid.space
            let gap = (size.width - margin * 2 - clefs) / CGFloat(max(notes.count, 1))
            var x = margin
            var index = 0
            for run in runs {
                context.clef(run.clef, at: x + grid.space * 0.3, grid, color: color)
                x += Self.clefRoom(run) * grid.space
                for note in run.notes {
                    context.note(note, clef: run.clef, at: x + gap / 2, grid, filled: marks.indices.contains(index) ? marks[index] : true, color: color)
                    x += gap
                    index += 1
                }
            }
        }
        // The lines run on to the edge of the screen, also past a camera at the side.
        .background {
            Canvas { context, size in
                context.staffLines(grid(runs, height: size.height), from: 0, to: size.width, color: color)
            }
            .ignoresSafeArea(edges: .horizontal)
        }
        .accessibilityHidden(true)
    }
}
