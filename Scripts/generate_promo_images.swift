// Generates the promotional images used in the README.
// Usage: swift Scripts/generate_promo_images.swift [output-dir]
// Writes hero.png, before-after.png, panel-demo.png (all @2x) into docs/assets.

import AppKit

func color(_ hex: UInt32, alpha: CGFloat = 1) -> NSColor {
    NSColor(
        srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
        green: CGFloat((hex >> 8) & 0xFF) / 255,
        blue: CGFloat(hex & 0xFF) / 255,
        alpha: alpha
    )
}

let brandGradient = [color(0x6FA8FF), color(0x7D6BF2), color(0x3E2F9E)]
let panelBackground = color(0x232329, alpha: 0.97)

// MARK: - Primitives

func fillGradient(_ colors: [NSColor], in path: NSBezierPath, angle: CGFloat) {
    NSGradient(colors: colors)?.draw(in: path, angle: angle)
}

@discardableResult
func drawText(
    _ string: String,
    at point: CGPoint,
    size: CGFloat,
    weight: NSFont.Weight = .regular,
    color textColor: NSColor = .white,
    centered: Bool = false
) -> CGSize {
    let attributes: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: size, weight: weight),
        .foregroundColor: textColor
    ]
    let attributed = NSAttributedString(string: string, attributes: attributes)
    let textSize = attributed.size()
    let origin = centered
        ? CGPoint(x: point.x - textSize.width / 2, y: point.y)
        : point
    attributed.draw(at: origin)
    return textSize
}

func drawSymbol(
    _ name: String,
    centeredAt center: CGPoint,
    pointSize: CGFloat,
    color tint: NSColor
) {
    guard let base = NSImage(systemSymbolName: name, accessibilityDescription: nil),
          let symbol = base.withSymbolConfiguration(
            NSImage.SymbolConfiguration(pointSize: pointSize, weight: .medium)
          ) else {
        return
    }
    let size = symbol.size
    let tinted = NSImage(size: size, flipped: false) { rect in
        symbol.draw(in: rect)
        tint.set()
        rect.fill(using: .sourceAtop)
        return true
    }
    tinted.draw(
        in: CGRect(
            x: center.x - size.width / 2,
            y: center.y - size.height / 2,
            width: size.width,
            height: size.height
        )
    )
}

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

func dashedStroke(_ path: NSBezierPath, color strokeColor: NSColor, lineWidth: CGFloat) {
    strokeColor.setStroke()
    path.lineWidth = lineWidth
    var pattern: [CGFloat] = [7, 5]
    path.setLineDash(&pattern, count: 2, phase: 0)
    path.stroke()
}

// MARK: - Screen mockup

struct MockupOptions {
    var showHiddenIcons = false
    var highlightNotch = false
    var showPanel = false
    var showStatusIcon = false
}

func drawScreenMockup(in rect: CGRect, options: MockupOptions) {
    NSGraphicsContext.current?.saveGraphicsState()
    let screenPath = NSBezierPath(roundedRect: rect, xRadius: 18, yRadius: 18)
    screenPath.addClip()

    fillGradient(brandGradient, in: NSBezierPath(rect: rect), angle: 260)

    let barHeight: CGFloat = 32
    let barRect = CGRect(x: rect.minX, y: rect.maxY - barHeight, width: rect.width, height: barHeight)
    color(0x0B0B10, alpha: 0.34).setFill()
    barRect.fill()
    let barCenterY = barRect.midY

    // App menus on the left.
    drawSymbol("apple.logo", centeredAt: CGPoint(x: rect.minX + 26, y: barCenterY), pointSize: 13, color: .white)
    var menuX = rect.minX + 48
    let menuLimit = rect.midX - rect.width * 0.085 - 60
    for (index, title) in ["Finder", "File", "Edit", "View", "Go"].enumerated() {
        guard menuX < menuLimit else {
            break
        }
        let width = drawText(
            title,
            at: CGPoint(x: menuX, y: barCenterY - 8),
            size: 13,
            weight: index == 0 ? .semibold : .regular,
            color: .white.withAlphaComponent(0.92)
        ).width
        menuX += width + 18
    }

    let notchWidth = rect.width * 0.17
    let notchRect = CGRect(
        x: rect.midX - notchWidth / 2,
        y: rect.maxY - barHeight,
        width: notchWidth,
        height: barHeight
    )

    // Icons that get swallowed by the notch (drawn first, covered next).
    if options.showHiddenIcons {
        let hiddenSymbols = ["dot.radiowaves.left.and.right", "keyboard", "moon.fill"]
        for (index, symbol) in hiddenSymbols.enumerated() {
            let x = notchRect.minX + 26 + CGFloat(index) * 34
            drawSymbol(symbol, centeredAt: CGPoint(x: x, y: barCenterY), pointSize: 13, color: .white)
        }
    }

    // Status icons on the right.
    var statusSymbols = ["clock", "magnifyingglass", "battery.75", "speaker.wave.2.fill", "wifi", "display"]
    if options.showStatusIcon {
        statusSymbols.insert("rectangle.topthird.inset.filled", at: 1)
    }
    var statusX = rect.maxX - 26
    for (index, symbol) in statusSymbols.enumerated() {
        if options.showStatusIcon, index == 1 {
            // Highlight the NotchDock status item.
            color(0x4C8DFF).setFill()
            NSBezierPath(
                roundedRect: CGRect(x: statusX - 14, y: barCenterY - 12, width: 28, height: 24),
                xRadius: 6, yRadius: 6
            ).fill()
        }
        drawSymbol(symbol, centeredAt: CGPoint(x: statusX, y: barCenterY), pointSize: 13, color: .white)
        statusX -= 36
    }

    // The notch itself.
    color(0x08080B).setFill()
    bottomRoundedPath(notchRect, radius: 9).fill()

    if options.highlightNotch {
        dashedStroke(
            NSBezierPath(
                roundedRect: notchRect.insetBy(dx: -30, dy: -4).offsetBy(dx: 0, dy: -2),
                xRadius: 8, yRadius: 8
            ),
            color: color(0xFF5B5B),
            lineWidth: 2.5
        )
    }

    if options.showPanel {
        drawDrawerPanel(below: notchRect, screenRect: rect)
    }

    NSGraphicsContext.current?.restoreGraphicsState()

    // Screen edge.
    color(0xFFFFFF, alpha: 0.10).setStroke()
    let border = NSBezierPath(roundedRect: rect, xRadius: 18, yRadius: 18)
    border.lineWidth = 1.5
    border.stroke()
}

func drawDrawerPanel(below notchRect: CGRect, screenRect: CGRect) {
    let panelWidth = screenRect.width * 0.40
    let panelHeight = screenRect.height * 0.44
    let panelRect = CGRect(
        x: notchRect.midX - panelWidth / 2,
        y: notchRect.minY - 22 - panelHeight,
        width: panelWidth,
        height: panelHeight
    )

    let panelPath = NSBezierPath(roundedRect: panelRect, xRadius: 16, yRadius: 16)
    let arrow = NSBezierPath()
    arrow.move(to: CGPoint(x: notchRect.midX, y: panelRect.maxY + 14))
    arrow.line(to: CGPoint(x: notchRect.midX + 16, y: panelRect.maxY - 2))
    arrow.line(to: CGPoint(x: notchRect.midX - 16, y: panelRect.maxY - 2))
    arrow.close()
    panelPath.append(arrow)

    NSGraphicsContext.current?.saveGraphicsState()
    let shadow = NSShadow()
    shadow.shadowColor = NSColor.black.withAlphaComponent(0.5)
    shadow.shadowOffset = NSSize(width: 0, height: -10)
    shadow.shadowBlurRadius = 26
    shadow.set()
    panelBackground.setFill()
    panelPath.fill()
    NSGraphicsContext.current?.restoreGraphicsState()

    // Header.
    drawSymbol(
        "rectangle.topthird.inset.filled",
        centeredAt: CGPoint(x: panelRect.minX + 26, y: panelRect.maxY - 26),
        pointSize: 13,
        color: .white
    )
    drawText(
        "NotchDock",
        at: CGPoint(x: panelRect.minX + 40, y: panelRect.maxY - 34),
        size: 14,
        weight: .semibold
    )

    // Item grid: colored circles with white symbols.
    let items: [(symbol: String, tint: UInt32)] = [
        ("wifi", 0x4C8DFF), ("dot.radiowaves.left.and.right", 0xA163F1),
        ("speaker.wave.2.fill", 0xFF7043), ("display", 0x2BBBAD),
        ("moon.fill", 0x7D6BF2), ("keyboard", 0x8E8E93),
        ("battery.75", 0x43A047), ("music.note", 0xE91E63)
    ]
    let columns = 4
    let cellWidth = (panelRect.width - 40) / CGFloat(columns)
    let topRowY = panelRect.maxY - 78
    let rowSpacing: CGFloat = 62
    for (index, item) in items.enumerated() {
        let column = index % columns
        let row = index / columns
        let center = CGPoint(
            x: panelRect.minX + 20 + cellWidth * (CGFloat(column) + 0.5),
            y: topRowY - CGFloat(row) * rowSpacing
        )
        color(item.tint).setFill()
        NSBezierPath(ovalIn: CGRect(x: center.x - 19, y: center.y - 19, width: 38, height: 38)).fill()
        drawSymbol(item.symbol, centeredAt: center, pointSize: 15, color: .white)
    }

    // Footer.
    drawText(
        "Customize…",
        at: CGPoint(x: panelRect.maxX - 116, y: panelRect.minY + 14),
        size: 13,
        color: .white.withAlphaComponent(0.85)
    )
    drawSymbol(
        "gearshape",
        centeredAt: CGPoint(x: panelRect.maxX - 24, y: panelRect.minY + 21),
        pointSize: 13,
        color: .white.withAlphaComponent(0.85)
    )
}

// MARK: - Compositions

func drawHero(size: CGSize) {
    let canvas = CGRect(origin: .zero, size: size)
    fillGradient([color(0x0F1223), color(0x1B1440)], in: NSBezierPath(rect: canvas), angle: 250)

    // Soft glow accents.
    color(0x6FA8FF, alpha: 0.14).setFill()
    NSBezierPath(ovalIn: CGRect(x: -160, y: 320, width: 620, height: 620)).fill()
    color(0x7D6BF2, alpha: 0.12).setFill()
    NSBezierPath(ovalIn: CGRect(x: 900, y: -260, width: 640, height: 640)).fill()

    // App icon.
    if let icon = NSImage(contentsOfFile: "Resources/AppIcon.icns") {
        icon.draw(in: CGRect(x: 76, y: 404, width: 168, height: 168))
    }

    drawText("NotchDock", at: CGPoint(x: 80, y: 300), size: 72, weight: .bold)
    drawText(
        "Your menu bar icons, rescued from the notch.",
        at: CGPoint(x: 82, y: 252),
        size: 26,
        weight: .medium,
        color: .white.withAlphaComponent(0.75)
    )

    let bullets = [
        "Hover the notch — hidden items appear in a panel",
        "Pin favorites, hide the noise",
        "Public APIs only, no menu bar hacks"
    ]
    for (index, bullet) in bullets.enumerated() {
        let y = 190 - CGFloat(index) * 42
        drawSymbol(
            "checkmark.circle.fill",
            centeredAt: CGPoint(x: 94, y: y + 11),
            pointSize: 16,
            color: color(0x2BBBAD)
        )
        drawText(
            bullet,
            at: CGPoint(x: 116, y: y),
            size: 19,
            color: .white.withAlphaComponent(0.88)
        )
    }

    drawScreenMockup(
        in: CGRect(x: 630, y: 84, width: 580, height: 430),
        options: MockupOptions(showPanel: true, showStatusIcon: true)
    )
}

func drawBeforeAfter(size: CGSize) {
    let canvas = CGRect(origin: .zero, size: size)
    color(0x0E0F14).setFill()
    canvas.fill()

    let leftRect = CGRect(x: 56, y: 116, width: 706, height: 470)
    let rightRect = CGRect(x: 838, y: 116, width: 706, height: 470)

    drawText(
        "Without NotchDock",
        at: CGPoint(x: leftRect.midX, y: leftRect.maxY + 26),
        size: 30, weight: .bold, color: color(0xFF5B5B), centered: true
    )
    drawText(
        "With NotchDock",
        at: CGPoint(x: rightRect.midX, y: rightRect.maxY + 26),
        size: 30, weight: .bold, color: color(0x2BBBAD), centered: true
    )

    drawScreenMockup(
        in: leftRect,
        options: MockupOptions(showHiddenIcons: true, highlightNotch: true)
    )
    drawScreenMockup(
        in: rightRect,
        options: MockupOptions(showPanel: true, showStatusIcon: true)
    )

    drawText(
        "Menu bar icons vanish behind the notch.",
        at: CGPoint(x: leftRect.midX, y: leftRect.minY - 52),
        size: 21, color: .white.withAlphaComponent(0.7), centered: true
    )
    drawText(
        "One hover — everything is right there.",
        at: CGPoint(x: rightRect.midX, y: rightRect.minY - 52),
        size: 21, color: .white.withAlphaComponent(0.7), centered: true
    )
}

func drawPanelDemo(size: CGSize) {
    let canvas = CGRect(origin: .zero, size: size)
    color(0x0E0F14).setFill()
    canvas.fill()

    let screenRect = CGRect(x: 60, y: 46, width: 880, height: 520)
    drawScreenMockup(
        in: screenRect,
        options: MockupOptions(showPanel: true, showStatusIcon: true)
    )

    // "Hover the notch" annotation above the screen, pointing at the notch.
    drawSymbol(
        "cursorarrow.rays",
        centeredAt: CGPoint(x: screenRect.midX - 78, y: screenRect.maxY + 26),
        pointSize: 18,
        color: .white
    )
    drawText(
        "Hover the notch",
        at: CGPoint(x: screenRect.midX - 58, y: screenRect.maxY + 16),
        size: 17,
        weight: .semibold,
        color: .white.withAlphaComponent(0.9)
    )
}

// MARK: - Rendering

func render(size: CGSize, scale: CGFloat, to path: String, draw: () -> Void) {
    let pixelWidth = Int(size.width * scale)
    let pixelHeight = Int(size.height * scale)
    guard let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: pixelWidth,
        pixelsHigh: pixelHeight,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    ), let context = NSGraphicsContext(bitmapImageRep: rep) else {
        fatalError("could not create bitmap for \(path)")
    }

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = context
    context.imageInterpolation = .high
    let transform = NSAffineTransform()
    transform.scale(by: scale)
    transform.concat()
    draw()
    context.flushGraphics()
    NSGraphicsContext.restoreGraphicsState()

    guard let png = rep.representation(using: .png, properties: [:]) else {
        fatalError("could not encode \(path)")
    }
    try! png.write(to: URL(fileURLWithPath: path))
    print("wrote \(path)")
}

let outputDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "docs/assets"
try FileManager.default.createDirectory(atPath: outputDir, withIntermediateDirectories: true)

render(size: CGSize(width: 1280, height: 640), scale: 2, to: "\(outputDir)/hero.png") {
    drawHero(size: CGSize(width: 1280, height: 640))
}
render(size: CGSize(width: 1600, height: 660), scale: 2, to: "\(outputDir)/before-after.png") {
    drawBeforeAfter(size: CGSize(width: 1600, height: 660))
}
render(size: CGSize(width: 1000, height: 640), scale: 2, to: "\(outputDir)/panel-demo.png") {
    drawPanelDemo(size: CGSize(width: 1000, height: 640))
}
