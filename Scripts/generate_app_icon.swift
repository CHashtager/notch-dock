// Generates the NotchDock app icon as an .iconset folder.
// Usage: swift Scripts/generate_app_icon.swift [output-iconset-dir]
// Then:  iconutil -c icns <output-iconset-dir> -o Resources/AppIcon.icns

import AppKit

let canvas: CGFloat = 1024

func color(_ hex: UInt32, alpha: CGFloat = 1) -> NSColor {
    NSColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: alpha
    )
}

// Rounded rect with only the bottom two corners rounded (the notch shape,
// drawn hanging down from the menu bar).
func bottomRoundedPath(_ rect: CGRect, radius: CGFloat) -> NSBezierPath {
    let path = NSBezierPath()
    path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
    path.line(to: CGPoint(x: rect.maxX, y: rect.maxY))
    path.line(to: CGPoint(x: rect.maxX, y: rect.minY + radius))
    path.appendArc(
        withCenter: CGPoint(x: rect.maxX - radius, y: rect.minY + radius),
        radius: radius, startAngle: 0, endAngle: 270, clockwise: true
    )
    path.line(to: CGPoint(x: rect.minX + radius, y: rect.minY))
    path.appendArc(
        withCenter: CGPoint(x: rect.minX + radius, y: rect.minY + radius),
        radius: radius, startAngle: 270, endAngle: 180, clockwise: true
    )
    path.close()
    return path
}

func drawArtwork() {
    // macOS icon grid: content squircle inset 100pt on a 1024 canvas.
    let squircle = NSBezierPath(
        roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824),
        xRadius: 184,
        yRadius: 184
    )
    NSGraphicsContext.current?.saveGraphicsState()
    squircle.addClip()

    // Wallpaper-style gradient background.
    NSGradient(colors: [
        color(0x6FA8FF),
        color(0x7D6BF2),
        color(0x3E2F9E)
    ])?.draw(in: CGRect(x: 100, y: 100, width: 824, height: 824), angle: 270)

    // Menu bar strip along the top.
    let barRect = CGRect(x: 100, y: 828, width: 824, height: 96)
    color(0xFFFFFF, alpha: 0.85).setFill()
    barRect.fill()

    // Status item dots on the right side of the menu bar.
    color(0x2B2B33, alpha: 0.55).setFill()
    for xCenter in [790.0, 848.0] {
        NSBezierPath(ovalIn: CGRect(x: xCenter - 15, y: 861, width: 30, height: 30)).fill()
    }

    // The notch.
    color(0x101014).setFill()
    bottomRoundedPath(
        CGRect(x: 362, y: 828, width: 300, height: 96),
        radius: 30
    ).fill()

    // Drawer panel below the notch, with a callout arrow pointing at it.
    let panelPath = NSBezierPath(
        roundedRect: CGRect(x: 252, y: 452, width: 520, height: 330),
        xRadius: 56,
        yRadius: 56
    )
    let arrow = NSBezierPath()
    arrow.move(to: CGPoint(x: 512, y: 822))
    arrow.line(to: CGPoint(x: 566, y: 770))
    arrow.line(to: CGPoint(x: 458, y: 770))
    arrow.close()
    panelPath.append(arrow)

    NSGraphicsContext.current?.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.35)
    shadow.shadowOffset = NSSize(width: 0, height: -18)
    shadow.shadowBlurRadius = 42
    shadow.set()
    color(0xF7F7FA, alpha: 0.97).setFill()
    panelPath.fill()
    NSGraphicsContext.current?.restoreGraphicsState()

    // Grid of "menu bar item" dots inside the panel.
    let dotColors: [NSColor] = [
        color(0x4C8DFF), color(0xA163F1), color(0xFF7043),
        color(0x2BBBAD), color(0xFFC53D), color(0x8E8E93)
    ]
    let columns = [372.0, 512.0, 652.0]
    let rows = [688.0, 546.0]
    for (index, dotColor) in dotColors.enumerated() {
        let x = columns[index % 3]
        let y = rows[index / 3]
        dotColor.setFill()
        NSBezierPath(ovalIn: CGRect(x: x - 44, y: y - 44, width: 88, height: 88)).fill()
    }

    NSGraphicsContext.current?.restoreGraphicsState()
}

func render(pixels: Int) -> Data {
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixels,
        pixelsHigh: pixels,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ), let context = NSGraphicsContext(bitmapImageRep: rep) else {
        fatalError("could not create bitmap for \(pixels)px")
    }

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    context.imageInterpolation = .high
    let transform = NSAffineTransform()
    transform.scale(by: CGFloat(pixels) / canvas)
    transform.concat()
    drawArtwork()
    context.flushGraphics()
    NSGraphicsContext.restoreGraphicsState()

    guard let png = rep.representation(using: .png, properties: [:]) else {
        fatalError("could not encode PNG for \(pixels)px")
    }
    return png
}

let outputDir = CommandLine.arguments.count > 1
    ? CommandLine.arguments[1]
    : ".build/AppIcon.iconset"
try FileManager.default.createDirectory(
    atPath: outputDir, withIntermediateDirectories: true
)

let entries: [(name: String, pixels: Int)] = [
    ("icon_16x16", 16), ("icon_16x16@2x", 32),
    ("icon_32x32", 32), ("icon_32x32@2x", 64),
    ("icon_128x128", 128), ("icon_128x128@2x", 256),
    ("icon_256x256", 256), ("icon_256x256@2x", 512),
    ("icon_512x512", 512), ("icon_512x512@2x", 1024)
]

for entry in entries {
    let path = "\(outputDir)/\(entry.name).png"
    try render(pixels: entry.pixels).write(to: URL(fileURLWithPath: path))
    print("wrote \(path)")
}
