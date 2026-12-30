import SwiftUI

/// The main menu is a line of music. Its four notes are the four places to go, F A C E,
/// and their names sit underneath like the words of a song.
struct HomeMenu: View {
    struct Item: Identifiable {
        let id: String
        let title: String
        let detail: String
        let note: Note
        var isMain = false
        let open: () -> Void
    }
    /// What the button under the staff does: usually the next level.
    struct Next {
        let title: String
        let detail: String
        let open: () -> Void
    }

    let items: [Item]
    let next: Next
    let openSettings: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize
    /// How wide the button is on a phone on its side, where it shares its row.
    @ScaledMetric(relativeTo: .title3) private var shortButton = 320

    var body: some View {
        GeometryReader { screen in
            let layout = ScreenLayout(screen, isLargeText: typeSize.isAccessibilitySize)
            if let fold = layout.foldAcross {
                // Like a book: the title page on the left, the music on the right.
                HStack(spacing: 0) {
                    VStack(spacing: 0) {
                        header(layout)
                        Spacer(minLength: 20)
                        nextButton(isShort: false)
                        MadeBy().padding(.top, 22)
                    }
                    .padding(.bottom, 8)
                    .frame(width: fold.lowerBound)
                    Color.clear.frame(width: fold.upperBound - fold.lowerBound)
                    staff(CGSize(width: layout.size.width - fold.upperBound, height: layout.size.height),
                          layout, beyond: (0, screen.safeAreaInsets.trailing))
                }
            } else if let fold = layout.foldDown {
                // Like a laptop: everything you tap is on the half that lies flat.
                VStack(spacing: 0) {
                    header(layout).frame(height: fold.lowerBound, alignment: .top)
                    Color.clear.frame(height: fold.upperBound - fold.lowerBound)
                    music(layout, height: layout.size.height - fold.upperBound - MadeBy.room, screen)
                    MadeBy()
                }
            } else {
                ViewThatFits(in: .vertical) {
                    page(layout, screen).frame(minHeight: layout.size.height)
                    ScrollView { page(layout, screen) }
                }
            }
        }
        .foregroundStyle(Theme.ink)
        .fontDesign(.serif)
        .background(Theme.field.ignoresSafeArea())
    }

    private func page(_ layout: ScreenLayout, _ screen: GeometryProxy) -> some View {
        VStack(spacing: 0) {
            header(layout)
            music(layout, height: layout.size.height - (layout.isShort ? 64 : 130 + MadeBy.room), screen)
            if !layout.isShort { MadeBy() }
        }
    }

    private func music(_ layout: ScreenLayout, height: CGFloat, _ screen: GeometryProxy) -> some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            staff(CGSize(width: layout.size.width, height: height - (layout.isShort ? 70 : 130)),
                  layout, beyond: (screen.safeAreaInsets.leading, screen.safeAreaInsets.trailing))
            Spacer(minLength: layout.isShort ? 4 : 16)
            nextButton(isShort: layout.isShort)
                .frame(maxWidth: .infinity)
                .overlay(alignment: .leading) {
                    // A phone on its side has no height to spare, but there is room beside the button.
                    if layout.isShort {
                        ViewThatFits(in: .horizontal) { MadeBy(); MadeBy(isBirdOnly: true) }
                            .padding(.leading, layout.margin)
                            .frame(width: max((layout.size.width - min(shortButton, 420)) / 2 - 8, 0), alignment: .leading)
                    }
                }
        }
        .padding(.bottom, layout.isShort ? 4 : min(layout.size.height * 0.025, 32))
    }

    private func staff(_ size: CGSize, _ layout: ScreenLayout, beyond: (CGFloat, CGFloat)) -> some View {
        // The clef and stems take up about seven and a half spaces, and the words the rest.
        let space = max(min(size.width * (layout.foldAcross == nil ? 0.075 : 0.062), (size.height - (layout.isWide && !layout.isShort ? 90 : 44)) / 7.6, 62), 18)
        return ViewThatFits(in: .horizontal) {
            if layout.isWide, !layout.isShort { Melody(items: items, space: space, margin: layout.margin, beyond: beyond, showsDetails: true) }
            Melody(items: items, space: space, margin: min(layout.margin, size.width * 0.06), beyond: beyond, showsDetails: false)
            Verses(items: items, margin: layout.margin, beyond: beyond)
        }
        .frame(maxHeight: layout.foldAcross == nil ? nil : .infinity)
    }

    private func nextButton(isShort: Bool) -> some View {
        VStack(spacing: 8) {
            Button(action: next.open) { Text(next.title) }
                .buttonStyle(MainButtonStyle())
                .frame(maxWidth: isShort ? min(shortButton, 420) : nil)
                .accessibilityLabel("\(next.title), \(next.detail)")
            if !isShort { Text(next.detail).foregroundStyle(Theme.fieldSoft).accessibilityHidden(true) }
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 24)
    }

    private func header(_ layout: ScreenLayout) -> some View {
        let isLarge = layout.isWide && !layout.isShort && layout.foldAcross == nil
        let title = Text(appName)
            .font(.system(size: isLarge ? 72 : 46, weight: .medium, design: .serif))
            .tracking(-1)
            .lineLimit(1).minimumScaleFactor(0.6)
            .accessibilityAddTraits(.isHeader)
        let line = Text("learn to read sheet music.")
            .font(isLarge ? .title2 : .title3)
            .foregroundStyle(Theme.fieldSoft)
        return HStack(alignment: .firstTextBaseline) {
            if layout.isShort {
                HStack(alignment: .firstTextBaseline, spacing: 18) { title; line.lineLimit(1) }
            } else {
                VStack(alignment: .leading, spacing: 8) { title; line.fixedSize(horizontal: false, vertical: true) }
            }
            Spacer(minLength: 12)
            Button(action: openSettings) {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 21))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("settings")
        }
        .padding(.leading, layout.margin)
        .padding(.trailing, layout.margin - 10)
        .padding(.top, layout.isShort ? 2 : 12)
    }
}

/// Who makes the app, quietly at the bottom.
private struct MadeBy: View {
    /// About how much height it takes.
    static let room: CGFloat = 32
    var isBirdOnly = false
    @ScaledMetric(relativeTo: .footnote) private var bird = 13

    var body: some View {
        HStack(spacing: 7) {
            LittleCommonsBird()
                .stroke(style: StrokeStyle(lineWidth: bird * LittleCommonsBird.line, lineCap: .round, lineJoin: .round))
                .frame(width: bird * LittleCommonsBird.aspect, height: bird)
            if !isBirdOnly { Text("by little commons").font(.footnote).lineLimit(1).fixedSize() }
        }
        .foregroundStyle(Theme.fieldSoft)
        .padding(.vertical, 8)
        // A signature, so it stays small and leaves the room to the menu.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("by little commons")
    }
}

/// The staff with a clef and a note over each word.
private struct Melody: View {
    let items: [HomeMenu.Item]
    let space: CGFloat
    let margin: CGFloat
    /// How far the lines run past the safe area, to the edges of the screen.
    let beyond: (leading: CGFloat, trailing: CGFloat)
    let showsDetails: Bool

    private var grid: StaffGrid { StaffGrid(space: space, bottom: space * 5.6) }
    private var clefStart: CGFloat { margin * 0.75 }

    var body: some View {
        EvenGaps(least: 8) {
            ForEach(items) { item in
                Button(action: item.open) {
                    VStack(spacing: 2) {
                        Color.clear.frame(height: space * 7.5)
                        Text(item.title).font(showsDetails ? .title : .title3).fontWeight(.medium)
                            .foregroundStyle(item.isMain ? Theme.accent : Theme.ink)
                        if showsDetails { Text(item.detail).font(.subheadline).foregroundStyle(Theme.fieldSoft) }
                    }
                    .lineLimit(1)
                    .padding(.bottom, 10)
                    .frame(maxWidth: .infinity)
                    .background {
                        Canvas { context, size in
                            context.melodyNote(item.note, at: size.width / 2, grid, color: item.isMain ? Theme.accent : Theme.ink)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(item.title), \(item.detail)")
                .accessibilityAddTraits(.isButton)
                .accessibilityAction(.default, item.open)
            }
        }
        .padding(.leading, clefStart + (MusicSign.treble.width + 0.2) * space)
        .padding(.trailing, margin * 0.3)
        .background {
            Canvas { context, size in
                context.staffLines(grid, from: 0, to: size.width)
                context.clef(.treble, at: beyond.leading + clefStart, grid)
            }
            .padding(.leading, -beyond.leading)
            .padding(.trailing, -beyond.trailing)
            .accessibilityHidden(true)
        }
    }
}

/// The same menu for large text: the staff on top, and the words one under the other.
private struct Verses: View {
    let items: [HomeMenu.Item]
    let margin: CGFloat
    let beyond: (leading: CGFloat, trailing: CGFloat)
    @ScaledMetric(relativeTo: .title2) private var head = 20

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Canvas { context, size in
                let grid = StaffGrid(space: 17, bottom: 95)
                context.staffLines(grid, from: 0, to: size.width)
                context.clef(.treble, at: beyond.leading + margin, grid)
                let start = beyond.leading + margin + 60, gap = (size.width - beyond.trailing - start) / CGFloat(items.count)
                for (index, item) in items.enumerated() {
                    context.melodyNote(item.note, at: start + gap * (CGFloat(index) + 0.5), grid, color: item.isMain ? Theme.accent : Theme.ink)
                }
            }
            .frame(height: 138)
            .padding(.leading, -beyond.leading)
            .padding(.trailing, -beyond.trailing)
            .accessibilityHidden(true)
            ForEach(items) { item in
                Button(action: item.open) {
                    HStack(alignment: .firstTextBaseline, spacing: 14) {
                        Notehead().fill(item.isMain ? Theme.accent : Theme.ink)
                            .frame(width: head * Notehead.ratio, height: head)
                        VStack(alignment: .leading, spacing: 0) {
                            Text(item.title).font(.title2.weight(.medium))
                            Text(item.detail).font(.subheadline).foregroundStyle(Theme.fieldSoft)
                        }
                        .multilineTextAlignment(.leading)
                    }
                    .padding(.horizontal, margin).padding(.vertical, 6)
                    .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(PressStyle())
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.vertical, 12)
    }
}

private extension GraphicsContext {
    /// A quarter note. Notes from the middle line up have their stem on the left, going down.
    func melodyNote(_ note: Note, at x: CGFloat, _ grid: StaffGrid, color: Color) {
        self.note(note, clef: .treble, at: x, grid, filled: true, color: color)
        let step = note.step(in: .treble)
        let side: CGFloat = step < 4 ? 1 : -1
        let width = max(grid.space * 0.1, 1.5)
        let stemX = x + side * (grid.space * Notehead.ratio / 2 - width / 2)
        var stem = Path()
        stem.move(to: CGPoint(x: stemX, y: grid.y(step) - side * grid.space * 0.12))
        stem.addLine(to: CGPoint(x: stemX, y: grid.y(step) - side * grid.space * 3.4))
        stroke(stem, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round))
    }
}

/// Side by side with the same gap between each, however wide the words are.
private struct EvenGaps: Layout {
    let least: CGFloat

    private func widths(_ subviews: Subviews) -> [CGFloat] { subviews.map { $0.sizeThatFits(.unspecified).width } }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let needed = widths(subviews).reduce(0, +) + least * CGFloat(subviews.count)
        return CGSize(width: max(needed, proposal.width ?? 0),
                      height: subviews.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let widths = widths(subviews)
        let gap = (bounds.width - widths.reduce(0, +)) / CGFloat(max(subviews.count, 1))
        var x = bounds.minX
        for (subview, width) in zip(subviews, widths) {
            subview.place(at: CGPoint(x: x, y: bounds.minY), proposal: ProposedViewSize(width: width + gap, height: bounds.height))
            x += width + gap
        }
    }
}

private struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(configuration.isPressed ? 0.5 : 1)
    }
}
