// Draws the app icon, light and dark: five staff lines that bend into an s, with one note on them.
// Run from the repo root: swift Scripts/GenerateIcon.swift
import CoreGraphics
import Foundation
import ImageIO

let sRGB = CGColorSpace(name: CGColorSpace.sRGB)!

func color(_ hex: Int) -> CGColor {
    CGColor(colorSpace: sRGB, components: [CGFloat(hex >> 16 & 255) / 255, CGFloat(hex >> 8 & 255) / 255, CGFloat(hex & 255) / 255, 1])!
}

func draw(field: Int, lines: Int, note: Int, to file: String) {
    // No alpha channel: the App Store doesn't accept icons with transparency.
    let context = CGContext(data: nil, width: 1024, height: 1024, bitsPerComponent: 8, bytesPerRow: 0, space: sRGB,
                            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    context.setFillColor(color(field))
    context.fill(CGRect(x: 0, y: 0, width: 1024, height: 1024))
    // y grows downwards from here on.
    context.translateBy(x: 0, y: 1024)
    context.scaleBy(x: 1, y: -1)

    // The middle line comes in at the top right, turns twice and leaves at the bottom left.
    // The other four keep the same distance from it all the way.
    let gap: CGFloat = 62, radius: CGFloat = 161, top = 512 - 2 * radius
    let left: CGFloat = 370, right: CGFloat = 654
    context.setStrokeColor(color(lines))
    context.setLineWidth(22)
    for line in -2...2 {
        let offset = CGFloat(line) * gap
        let path = CGMutablePath()
        path.move(to: CGPoint(x: 1060, y: top + offset))
        path.addLine(to: CGPoint(x: left, y: top + offset))
        path.addArc(center: CGPoint(x: left, y: top + radius), radius: radius - offset,
                    startAngle: -.pi / 2, endAngle: .pi / 2, clockwise: true)
        path.addLine(to: CGPoint(x: right, y: top + 2 * radius - offset))
        path.addArc(center: CGPoint(x: right, y: top + 3 * radius), radius: radius + offset,
                    startAngle: -.pi / 2, endAngle: .pi / 2, clockwise: false)
        path.addLine(to: CGPoint(x: -40, y: top + 4 * radius + offset))
        context.addPath(path)
        context.strokePath()
    }

    // One note in the middle, with a little room around it.
    context.translateBy(x: 512, y: 512)
    context.rotate(by: -20 * .pi / 180)
    context.setFillColor(color(field))
    context.fillEllipse(in: CGRect(x: -118, y: -82, width: 236, height: 164))
    context.setFillColor(color(note))
    context.fillEllipse(in: CGRect(x: -98, y: -63, width: 196, height: 126))

    let image = CGImageDestinationCreateWithURL(URL(fileURLWithPath: file) as CFURL, "public.png" as CFString, 1, nil)!
    CGImageDestinationAddImage(image, context.makeImage()!, nil)
    precondition(CGImageDestinationFinalize(image), "Couldn't write \(file)")
}

let folder = "NoteGarden/Assets.xcassets/AppIcon.appiconset"
draw(field: 0xd1c4d9, lines: 0x5b3468, note: 0xf7f0e2, to: "\(folder)/AppIcon.png")
draw(field: 0x2c2233, lines: 0xd3b8e0, note: 0xf7f0e2, to: "\(folder)/AppIcon-dark.png")
