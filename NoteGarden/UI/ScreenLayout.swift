import SwiftUI

/// How a screen is arranged. It follows the window's size and the fold, never the device,
/// so it holds in Split View, on iPhone Duo and while a window is resized.
struct ScreenLayout {
    enum Style {
        /// One thing under the other.
        case stacked
        /// Side by side: a phone on its side, or a screen folded like a book.
        case beside
    }

    let style: Style
    let size: CGSize
    /// A phone on its side.
    let isShort: Bool
    private let isLargeText: Bool
    /// A half-open fold running side to side. The staff goes above it and the answers below.
    let foldDown: ClosedRange<CGFloat>?
    /// A half-open fold running top to bottom, like the middle of a book.
    let foldAcross: ClosedRange<CGFloat>?

    init(_ screen: GeometryProxy, isLargeText: Bool) {
        size = screen.size
        self.isLargeText = isLargeText
        // At the largest text sizes everything scrolls in one column instead.
        let fold = isLargeText ? nil : Self.fold(in: screen)
        if let fold, fold.height > fold.width {
            foldAcross = fold.minX...fold.maxX
            foldDown = nil
        } else {
            foldAcross = nil
            foldDown = fold.map { $0.minY...$0.maxY }
        }
        isShort = size.width > size.height && size.height < 520
        style = !isLargeText && (foldAcross != nil || (foldDown == nil && isShort)) ? .beside : .stacked
    }

    /// Room for four answers in one row.
    var isWide: Bool { size.width >= 600 }
    /// Staffs on a page to read are larger on an iPad, and smaller on a short phone, where they would run past the button.
    var staffScale: CGFloat { size.width >= 700 && size.height >= 900 ? 1.4 : size.height < 640 && !isLargeText ? 0.8 : 1 }
    var margin: CGFloat { size.width >= 700 ? min(size.width * 0.08, 96) : 24 }

    /// The width of the second of two parts, when the first has `share` of it.
    func controlsWidth(share: CGFloat) -> CGFloat {
        guard style == .beside else { return size.width }
        return size.width - (foldAcross?.upperBound ?? size.width * share)
    }

    /// The part of the screen the fold takes up, while it is bent.
    private static func fold(in screen: GeometryProxy) -> CGRect? {
        guard #available(iOS 27.1, macOS 27.1, *),
              let region = screen.reservedRegions(kind: .division).first(where: \.isActive) else { return nil }
        let margins = region.margins
        let area = CGRect(x: region.frame.minX - margins.leading, y: region.frame.minY - margins.top,
                          width: region.frame.width + margins.leading + margins.trailing,
                          height: region.frame.height + margins.top + margins.bottom)
            .intersection(CGRect(origin: .zero, size: screen.size))
        return area.isNull ? nil : area
    }
}

/// Two parts, one above the other or side by side, that leave a fold between them clear.
struct TwoParts<First: View, Second: View>: View {
    let layout: ScreenLayout
    /// The first part's share of the width when there is no fold. Stacked parts share the height as they need.
    var share = 0.5
    @ViewBuilder let first: First
    @ViewBuilder let second: Second

    var body: some View {
        if layout.style == .beside {
            HStack(spacing: 0) {
                first.frame(width: layout.foldAcross?.lowerBound ?? layout.size.width * share)
                if let fold = layout.foldAcross { Color.clear.frame(width: fold.upperBound - fold.lowerBound) }
                second.frame(maxWidth: .infinity)
            }
        } else {
            VStack(spacing: 0) {
                first.frame(height: layout.foldDown?.lowerBound)
                if let fold = layout.foldDown { Color.clear.frame(height: fold.upperBound - fold.lowerBound) }
                second
            }
        }
    }
}

extension EnvironmentValues {
    /// How large to draw the staffs on a page to read. Their words never get smaller.
    @Entry var staffScale: CGFloat = 1
}

/// A page to read, which scrolls. On a screen folded like a book, or a phone on its side, it becomes two pages next to each other.
struct Spread<First: View, Second: View, Foot: View>: View {
    let spacing: CGFloat
    @ViewBuilder let first: First
    @ViewBuilder let second: Second
    /// Always in reach at the bottom, instead of at the end of a long page.
    @ViewBuilder let foot: Foot
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        GeometryReader { screen in
            let layout = ScreenLayout(screen, isLargeText: typeSize.isAccessibilitySize)
            if let fold = layout.foldAcross {
                HStack(spacing: 0) {
                    page { first }.frame(width: fold.lowerBound)
                    Color.clear.frame(width: fold.upperBound - fold.lowerBound)
                    page { second }.safeAreaInset(edge: .bottom, spacing: 0) { foot }
                }
            } else if layout.style == .beside {
                // A phone on its side is too short for one above the other.
                HStack(spacing: 0) {
                    page { first }.safeAreaInset(edge: .bottom, spacing: 0) { foot }.frame(width: screen.size.width * 0.46)
                    page { second }
                }
            } else {
                page { first; second }.safeAreaInset(edge: .bottom, spacing: 0) { foot }
                    .environment(\.staffScale, layout.staffScale)
            }
        }
    }

    private func page(@ViewBuilder _ content: () -> some View) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: spacing, content: content).padding(.vertical, 20)
        }
    }
}
