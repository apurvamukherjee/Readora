// Draws the DMG window's background: the brand over an open book, with an arrow from the app's page to the Applications page.
// Light, because Finder draws the icon labels in black whatever the art.
//   swift scripts/dmg-background.swift <out-dir>   writes background.png and background@2x.png
import AppKit

let size = CGSize(width: 600, height: 400)
/// Where the icons' centres land. Finder settles them 35 pt below the position make-dmg.sh asks for.
let slotY: CGFloat = 240, appX: CGFloat = 150, applicationsX: CGFloat = 450
let middle = size.width / 2

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}
let ink = color(0x12151B), accent = color(0x6572E0)

func serif(_ size: CGFloat, _ weight: NSFont.Weight, italic: Bool = false) -> NSFont {
    let base = NSFont.systemFont(ofSize: size, weight: weight)
    guard let design = base.fontDescriptor.withDesign(.serif) else { return base }
    return NSFont(descriptor: italic ? design.withSymbolicTraits(.italic) : design, size: size) ?? base
}

func text(_ string: String, _ font: NSFont, _ color: NSColor, kern: CGFloat = 0) -> NSAttributedString {
    NSAttributedString(string: string, attributes: [.font: font, .foregroundColor: color, .kern: kern])
}

/// One page, from the gutter to the outer edge. `side` is -1 for the left page and 1 for the right.
func page(_ side: CGFloat, inset: CGFloat, drop: CGFloat) -> NSBezierPath {
    let outer = middle + side * (266 - inset), top = 118 + drop, bottom = 327 + drop
    let path = NSBezierPath()
    path.move(to: CGPoint(x: middle, y: top + 10))
    path.curve(to: CGPoint(x: outer, y: top), controlPoint1: CGPoint(x: middle + side * 50, y: top - 14), controlPoint2: CGPoint(x: middle + side * 150, y: top - 6))
    path.line(to: CGPoint(x: outer, y: bottom))
    path.curve(to: CGPoint(x: middle, y: bottom + 10), controlPoint1: CGPoint(x: middle + side * 150, y: bottom - 6), controlPoint2: CGPoint(x: middle + side * 50, y: bottom - 14))
    path.close()
    return path
}

func drawBook() {
    NSGraphicsContext.saveGraphicsState()
    let shadow = NSShadow()
    (shadow.shadowColor, shadow.shadowBlurRadius, shadow.shadowOffset) = (color(0x2B3A67, 0.35), 22, CGSize(width: 0, height: -10))
    shadow.set()
    color(0x2B3A67).setFill()
    NSBezierPath(roundedRect: CGRect(x: middle - 276, y: 122, width: 552, height: 224), xRadius: 9, yRadius: 9).fill()
    NSGraphicsContext.restoreGraphicsState()

    for side in [CGFloat(-1), 1] {
        for sheet in [CGFloat(3), 2, 1] {
            let under = page(side, inset: -sheet * 1.6, drop: sheet * 2)
            color(0xF1EEE6).setFill(); under.fill()
            color(0xC9C4B6).setStroke(); under.lineWidth = 0.6; under.stroke()
        }
        let top = page(side, inset: 0, drop: 0)
        // Pages darken as they bend into the gutter.
        NSGradient(colorsAndLocations: (color(0xD9D4C7), 0), (color(0xF6F3EB), 0.14), (color(0xFFFDF8), 0.5), (color(0xFAF7F0), 1))?
            .draw(in: top, angle: side > 0 ? 0 : 180)

        NSGraphicsContext.saveGraphicsState()
        top.addClip()
        let left = side < 0 ? middle - 244 : middle + 28
        // Faint lines of text, with the gaps a paragraph has.
        for (row, length) in [1, 0.96, 1, 0.62, 0, 1, 0.98, 0.94, 1, 0.97, 1, 0.45, 0, 1, 0.96, 1].enumerated() where length > 0 {
            ink.withAlphaComponent(0.055).setFill()
            NSBezierPath(roundedRect: CGRect(x: left, y: 134 + CGFloat(row) * 12.4, width: 216 * length, height: 3.4), xRadius: 1.7, yRadius: 1.7).fill()
        }
        // Two highlighted passages, in the app's own highlight colours.
        let marks: [(CGFloat, CGFloat, CGFloat, UInt32)] = side < 0 ? [(0, 0, 150, 0xFACC15)] : [(1, 40, 130, 0x60A5FA)]
        for (row, x, width, hex) in marks {
            color(hex, 0.42).setFill()
            NSBezierPath(roundedRect: CGRect(x: left + x, y: 130.5 + row * 12.4, width: width, height: 10.4), xRadius: 2, yRadius: 2).fill()
        }
        // A soft clearing, so the icon and its label stay readable over the text.
        let slot = CGPoint(x: side < 0 ? appX : applicationsX, y: slotY + 12)
        NSGradient(colorsAndLocations: (color(0xFFFDF8), 0), (color(0xFFFDF8, 0.96), 0.66), (color(0xFFFDF8, 0), 1))?
            .draw(fromCenter: slot, radius: 0, toCenter: slot, radius: 112, options: [])
        NSGraphicsContext.restoreGraphicsState()
    }

    let ribbon = NSBezierPath()
    ribbon.move(to: CGPoint(x: 508, y: 113)); ribbon.line(to: CGPoint(x: 524, y: 113)); ribbon.line(to: CGPoint(x: 524, y: 160))
    ribbon.line(to: CGPoint(x: 516, y: 152)); ribbon.line(to: CGPoint(x: 508, y: 160)); ribbon.close()
    accent.setFill(); ribbon.fill()
}

/// The open book from the app icon.
func drawMark(_ origin: CGPoint, width: CGFloat) {
    let half = width / 2, height = width * 0.62
    for side in [CGFloat(-1), 1] {
        let spine = origin.x + half + side * 0.7, outer = origin.x + half + side * half, y = origin.y
        let leaf = NSBezierPath()
        leaf.move(to: CGPoint(x: spine, y: y + 4))
        leaf.curve(to: CGPoint(x: outer, y: y + 2), controlPoint1: CGPoint(x: spine + side * half * 0.35, y: y - 1), controlPoint2: CGPoint(x: spine + side * half * 0.7, y: y - 1))
        leaf.line(to: CGPoint(x: outer, y: y + height))
        leaf.curve(to: CGPoint(x: spine, y: y + height + 2), controlPoint1: CGPoint(x: spine + side * half * 0.7, y: y + height - 3), controlPoint2: CGPoint(x: spine + side * half * 0.35, y: y + height - 3))
        leaf.close()
        (side < 0 ? accent : ink).setFill(); leaf.fill()
    }
}

func draw() {
    let all = CGRect(origin: .zero, size: size)
    NSGradient(starting: color(0xF7F8FF), ending: color(0xCDD3F3))?.draw(in: all, angle: 70)
    NSGradient(starting: color(0xFFFFFF, 0.95), ending: color(0xFFFFFF, 0))?
        .draw(fromCenter: CGPoint(x: 120, y: -30), radius: 0, toCenter: CGPoint(x: 120, y: -30), radius: 420, options: [])

    let word = text("Readora", serif(33, .bold), ink, kern: -0.6), signature = text("by Apurva", serif(17, .medium, italic: true), ink.withAlphaComponent(0.6))
    let mark: CGFloat = 38, gap: CGFloat = 11
    var x = (size.width - mark - gap * 2 - word.size().width - signature.size().width) / 2
    drawMark(CGPoint(x: x, y: 39), width: mark)
    x += mark + gap
    let baseline: CGFloat = 64
    word.draw(at: CGPoint(x: x, y: baseline - serif(33, .bold).ascender))
    x += word.size().width + gap
    signature.draw(at: CGPoint(x: x, y: baseline - serif(17, .medium, italic: true).ascender))
    let tagline = text("Your personal world of reading", .systemFont(ofSize: 12, weight: .medium), ink.withAlphaComponent(0.55))
    tagline.draw(at: CGPoint(x: (size.width - tagline.size().width) / 2, y: 78))

    drawBook()

    let from = appX + 84, to = applicationsX - 84, dots = 8
    for index in 0 ..< dots {
        let t = CGFloat(index) / CGFloat(dots - 1), r = 2.2 + 0.8 * t, dotX = from + (to - 28 - from) * t
        accent.withAlphaComponent(0.3 + 0.6 * t).setFill()
        NSBezierPath(ovalIn: CGRect(x: dotX - r, y: slotY - r, width: r * 2, height: r * 2)).fill()
    }
    let chevron = NSBezierPath()
    (chevron.lineWidth, chevron.lineCapStyle, chevron.lineJoinStyle) = (4, .round, .round)
    chevron.move(to: CGPoint(x: to - 14, y: slotY - 13)); chevron.line(to: CGPoint(x: to, y: slotY)); chevron.line(to: CGPoint(x: to - 14, y: slotY + 13))
    accent.setStroke(); chevron.stroke()

    // Above y 368: a Finder with the path bar on covers what is below.
    let hint = text("Drag Readora to Applications", .systemFont(ofSize: 12.5, weight: .medium), ink.withAlphaComponent(0.65))
    hint.draw(at: CGPoint(x: (size.width - hint.size().width) / 2, y: 349))
}

let out = URL(filePath: CommandLine.arguments[1])
for (scale, name) in [(1, "background.png"), (2, "background@2x.png")] {
    guard let bitmap = NSBitmapImageRep(
        bitmapDataPlanes: nil, pixelsWide: Int(size.width) * scale, pixelsHigh: Int(size.height) * scale, bitsPerSample: 8, samplesPerPixel: 4,
        hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0
    ), let context = NSGraphicsContext(bitmapImageRep: bitmap) else { fatalError("could not create a \(scale)x bitmap") }
    // Points, so tiffutil pairs the two sizes as one Retina image.
    context.cgContext.translateBy(x: 0, y: size.height * CGFloat(scale))
    context.cgContext.scaleBy(x: CGFloat(scale), y: -CGFloat(scale))
    NSGraphicsContext.current = NSGraphicsContext(cgContext: context.cgContext, flipped: true)
    draw()
    bitmap.size = size
    guard let png = bitmap.representation(using: .png, properties: [:]) else { fatalError("could not encode \(name)") }
    try png.write(to: out.appending(path: name))
}
