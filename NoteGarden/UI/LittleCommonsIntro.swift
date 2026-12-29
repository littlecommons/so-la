//
//  LittleCommonsIntro.swift
//  The little commons opening, the same in every app: the bird is drawn in one
//  line, then opens out into the name, then the app appears. About two seconds,
//  once per launch. Tap to skip. It moves on only with frames that are shown, so
//  a slow launch makes it longer but never skips part of the drawing, and it waits
//  until the app is in front, so it doesn't play unseen when the system starts the
//  app in the background.
//
//  Use it on the root view, inside a WindowGroup:  RootView().littleCommonsIntro()
//  The app keeps loading underneath. Pass `isEnabled: false` when the app was
//  opened for something in particular (a notification, a widget, a link): the
//  intro then doesn't play in that launch. If that takes a moment to find out,
//  pass nil until you know: only the plain background shows, for a second at most.
//  Launch with `-skip-intro` for tests and screenshots.
//  Sheets and alerts appear above the intro, so hold any that show at launch
//  until `onFinish`. It runs once: after the intro has gone or was tapped away,
//  or straight away when the intro doesn't play.
//

import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

extension View {
    func littleCommonsIntro(isEnabled: Bool? = true, onFinish: @escaping () -> Void = {}) -> some View {
        modifier(LittleCommonsIntro(isEnabled: isEnabled, onFinish: onFinish))
    }
}

/// The bird as one unbroken pen line, from tail to wing.
nonisolated struct LittleCommonsBird: Shape {
    static let aspect: CGFloat = 61.4 / 42
    static let line: CGFloat = 5.0 / 42

    func path(in rect: CGRect) -> Path {
        let s = rect.height / 42
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + (x - 1.5) * s, y: rect.minY + (y - 11.9) * s)
        }
        var path = Path()
        path.move(to: p(4, 49.5))
        path.addCurve(to: p(24.5, 31), control1: p(12.5, 45.5), control2: p(19.5, 39))
        path.addCurve(to: p(42.6, 14.4), control1: p(29.5, 22.6), control2: p(34.6, 14.4))
        path.addCurve(to: p(53, 22.6), control1: p(48.4, 14.4), control2: p(52.2, 17.8))
        path.addLine(to: p(60.4, 25.8))
        path.addLine(to: p(53.4, 29.2))
        path.addLine(to: p(53, 22.6))
        path.addLine(to: p(53.4, 29.2))
        path.addCurve(to: p(33, 51.4), control1: p(53.6, 41.6), control2: p(45, 51.4))
        path.addCurve(to: p(22, 39.4), control1: p(23, 51.4), control2: p(18.4, 44.4))
        path.addCurve(to: p(40, 41), control1: p(25.8, 34.4), control2: p(35.6, 34.6))
        return path
    }
}

/// The bird and the name. `drawn` and `open` go from 0 to 1.
struct LittleCommonsMark: View {
    @Environment(\.colorScheme) private var scheme
    var drawn: CGFloat = 1
    var open: CGFloat = 1
    var height: CGFloat = 40

    private var ink: Color {
        scheme == .dark ? Color(red: 240 / 255, green: 231 / 255, blue: 217 / 255)
                        : Color(red: 42 / 255, green: 37 / 255, blue: 33 / 255)
    }

    var body: some View {
        HStack(spacing: 0) {
            LittleCommonsBird()
                .trim(from: 0, to: drawn)
                .stroke(style: StrokeStyle(lineWidth: height * LittleCommonsBird.line, lineCap: .round, lineJoin: .round))
                .frame(width: height * LittleCommonsBird.aspect, height: height)
            LittleCommonsReveal(amount: open) {
                Text(verbatim: "little commons")
                    .font(.system(size: height * 0.85, weight: .medium, design: .serif))
                    .tracking(-height * 0.028)
                    .textCase(nil)
                    .fixedSize()
                    .padding(.leading, height * 0.3)
                    .padding(.trailing, 2)
            }
            .clipped()
            .opacity(open)
        }
        .foregroundStyle(ink)
        // A logo: it never flips in right-to-left languages.
        .environment(\.layoutDirection, .leftToRight)
    }
}

/// Gives its content part of its width, so the bird slides aside as the name opens.
nonisolated private struct LittleCommonsReveal: Layout {
    var amount: CGFloat
    var animatableData: CGFloat {
        get { amount }
        set { amount = newValue }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let full = subviews.first?.sizeThatFits(.unspecified) ?? .zero
        return CGSize(width: full.width * min(max(amount, 0), 1), height: full.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, proposal: .unspecified)
    }
}

/// Counts only time that was shown: a frame that took long counts as a short one.
@MainActor private final class LittleCommonsClock {
    private var last: Date?
    private var elapsed: Double = 0

    func tick(_ date: Date) -> Double {
        if let last { elapsed += min(max(date.timeIntervalSince(last), 0), 0.05) }
        last = date
        return elapsed
    }
}

/// How far a movement is at `time`, from 0 to 1, on the curve (x1, 0) (x2, 1).
nonisolated private func littleCommonsEase(_ time: Double, from start: Double, lasting duration: Double, _ x1: Double, _ x2: Double) -> CGFloat {
    let x = (time - start) / duration
    if x <= 0 { return 0 }
    if x >= 1 { return 1 }
    var low = 0.0, high = 1.0
    for _ in 0..<20 {
        let t = (low + high) / 2
        let here = 3 * (1 - t) * (1 - t) * t * x1 + 3 * (1 - t) * t * t * x2 + t * t * t
        if here < x { low = t } else { high = t }
    }
    return CGFloat(low * low * (3 - 2 * low))
}

private struct LittleCommonsIntro: ViewModifier {
    private struct Moment: Equatable {
        var isEnabled: Bool?
        var inFront: Bool
    }

    @MainActor private static var played = ProcessInfo.processInfo.arguments.contains("-skip-intro")

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme
    @Environment(\.scenePhase) private var phase
    let isEnabled: Bool?
    let onFinish: () -> Void
    @State private var showing = !LittleCommonsIntro.played
    @State private var ended = false
    /// This window is the one that plays it; other windows go straight to the app.
    @State private var claimed = false
    @State private var clock = LittleCommonsClock()
    /// The app is in front but this window was never told, so go by the app instead.
    @State private var untold = false

    private var paper: Color {
        scheme == .dark ? Color(red: 28 / 255, green: 25 / 255, blue: 23 / 255)
                        : Color(red: 247 / 255, green: 240 / 255, blue: 226 / 255)
    }

    private var inFront: Bool {
        #if canImport(UIKit)
        phase == .active || untold
        #else
        // On the Mac a window can be in full view behind another app's.
        true
        #endif
    }

    func body(content: Content) -> some View {
        content.overlay {
            if showing && isEnabled != false {
                ZStack {
                    paper.ignoresSafeArea()
                    if claimed && isEnabled == true {
                        TimelineView(.animation(minimumInterval: nil, paused: !inFront)) { frame in
                            drawing(at: clock.tick(frame.date))
                        }
                    }
                }
                .contentShape(Rectangle())
                .onTapGesture(perform: finish)
                // VoiceOver goes straight to the app.
                .accessibilityHidden(true)
                .transition(.opacity)
            }
        }
        .task(id: Moment(isEnabled: isEnabled, inFront: inFront)) { await run() }
    }

    /// The bird is whole before the name starts to open.
    private func drawing(at time: Double) -> some View {
        LittleCommonsMark(drawn: reduceMotion ? 1 : littleCommonsEase(time, from: 0, lasting: 0.9, 0.45, 0.2),
                          open: reduceMotion ? 1 : littleCommonsEase(time, from: 0.9, lasting: 0.45, 0.3, 0.1))
            .background {
                if time >= (reduceMotion ? 0.9 : 1.85) { Color.clear.onAppear(perform: finish) }
            }
    }

    private func run() async {
        guard showing else { return end() }
        if isEnabled == false {
            // Final for this launch, also when it is still in the background.
            Self.played = true
            return stop()
        }
        guard inFront else { return await waitToBeTold() }
        if !claimed {
            guard !Self.played else { return stop() }
            Self.played = true
            claimed = true
        }
        if isEnabled == nil {
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            if !Task.isCancelled { finish() }
        }
    }

    /// Without this, a window that never hears it is in front would stay covered.
    private func waitToBeTold() async {
        #if canImport(UIKit)
        var seconds = 0
        while !Task.isCancelled && seconds < 2 {
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            seconds = UIApplication.shared.applicationState == .active ? seconds + 1 : 0
        }
        if !Task.isCancelled { untold = true }
        #endif
    }

    private func stop() {
        showing = false
        end()
    }

    private func finish() {
        guard showing else { return }
        withAnimation(.easeOut(duration: 0.25)) { showing = false }
        Task {
            try? await Task.sleep(nanoseconds: 250_000_000)
            end()
        }
    }

    private func end() {
        guard !ended else { return }
        ended = true
        onFinish()
    }
}
