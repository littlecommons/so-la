import SwiftUI
#if canImport(UIKit)
import UIKit
#else
import AppKit
#endif

/// The app's name as people see it. The one under the icon is INFOPLIST_KEY_CFBundleDisplayName.
let appName = "so la"

/// Paper and ink are shared by every little commons app. Heather is this one's own color.
enum Theme {
    static let paper = color(0xf7f0e2, dark: 0x1c1917)
    static let ink = color(0x2a2521, dark: 0xf0e7d9)
    static let soft = color(0x655a4e, dark: 0xb5a999)
    static let rule = color(0xdfd3bf, dark: 0x3a332d)
    /// The heather behind the staff, a deeper shade of it, and quiet text on either.
    static let field = color(0xd1c4d9, dark: 0x3a2f42)
    static let track = color(0xbfaecb, dark: 0x524360)
    /// Notes you can tap: lighter than the heather in both looks, like paper in light mode.
    static let head = color(0xf7f0e2, dark: 0x5f4e6e)
    static let fieldSoft = color(0x4d4353, dark: 0xcbbfd0)
    /// Fills and links. Text on it is `paper`.
    static let accent = color(0x5b3468, dark: 0xd3b8e0)

    private static func color(_ light: Int, dark: Int) -> Color {
        func part(_ hex: Int, _ shift: Int) -> CGFloat { CGFloat(hex >> shift & 255) / 255 }
        #if canImport(UIKit)
        return Color(UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: part(hex, 16), green: part(hex, 8), blue: part(hex, 0), alpha: 1)
        })
        #else
        return Color(NSColor(name: nil) { appearance in
            let hex = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua ? dark : light
            return NSColor(srgbRed: part(hex, 16), green: part(hex, 8), blue: part(hex, 0), alpha: 1)
        })
        #endif
    }
}

extension Text {
    /// Text with note names in it. The system's ♭ brings wide gaps, which this closes.
    /// `size` is about how large the text is.
    init(notes text: String, size: CGFloat = 17) {
        var styled = AttributedString()
        for (index, character) in text.enumerated() {
            var part = AttributedString(String(character))
            let next = text.dropFirst(index + 1).first
            if next == "♭" { part.kern = -size * 0.16 }
            if character == "♭", next != nil, next != " " { part.kern = -size * 0.1 }
            styled.append(part)
        }
        self.init(styled)
    }
}

/// A notehead: an oval leaning up to the right. It is also the shape of everything you answer with.
struct Notehead: Shape {
    /// How wide a head is for its height.
    static let ratio = 1.42

    func path(in rect: CGRect) -> Path {
        let angle = 20 * Double.pi / 180
        let (sine, cosine) = (sin(angle), cos(angle))
        // The oval that touches all four sides of `rect` once it is turned.
        let (w, h) = (rect.width * rect.width / 4, rect.height * rect.height / 4)
        let spread = cosine * cosine - sine * sine
        let long = max((w * cosine * cosine - h * sine * sine) / spread, 0).squareRoot()
        let short = max((h * cosine * cosine - w * sine * sine) / spread, 0).squareRoot()
        return Path(ellipseIn: CGRect(x: -long, y: -short, width: long * 2, height: short * 2))
            .applying(CGAffineTransform(rotationAngle: -angle))
            .applying(CGAffineTransform(translationX: rect.midX, y: rect.midY))
    }
}

/// The filled button that moves you on, used once per screen.
struct MainButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title3.weight(.medium))
            .foregroundStyle(Theme.paper)
            .padding(.horizontal, 28).padding(.vertical, 12)
            .frame(maxWidth: 420, minHeight: 56)
            .background(Theme.accent, in: Capsule())
            .contentShape(Capsule())
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}
