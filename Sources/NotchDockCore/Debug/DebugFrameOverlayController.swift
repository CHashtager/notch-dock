import AppKit

@MainActor
final class DebugFrameOverlayController {
    private var window: NSWindow?

    func show(geometry: ScreenGeometrySnapshot, items: [MenuBarItemModel]) {
        guard !geometry.screenFrame.isEmpty else {
            hide()
            return
        }

        let contentView = DebugFrameOverlayView(
            screenFrame: geometry.screenFrame,
            notchRect: geometry.notchRect,
            itemFrames: items.map(\.frame)
        )

        let window = self.window ?? NSWindow(
            contentRect: geometry.screenFrame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.setFrame(geometry.screenFrame, display: true)
        window.contentView = contentView
        window.backgroundColor = .clear
        window.isOpaque = false
        window.ignoresMouseEvents = true
        window.level = .floating
        window.collectionBehavior = [.canJoinAllSpaces, .transient, .fullScreenAuxiliary]
        window.orderFrontRegardless()
        self.window = window
    }

    func hide() {
        window?.orderOut(nil)
    }
}

private final class DebugFrameOverlayView: NSView {
    private let screenFrame: CGRect
    private let notchRect: CGRect?
    private let itemFrames: [CGRect]

    init(screenFrame: CGRect, notchRect: CGRect?, itemFrames: [CGRect]) {
        self.screenFrame = screenFrame
        self.notchRect = notchRect
        self.itemFrames = itemFrames
        super.init(frame: CGRect(origin: .zero, size: screenFrame.size))
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
    }

    required init?(coder: NSCoder) {
        nil
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)

        NSColor.systemOrange.withAlphaComponent(0.75).setStroke()
        if let notchRect {
            stroke(rect: localRect(notchRect), lineWidth: 2)
        }

        NSColor.systemTeal.withAlphaComponent(0.65).setStroke()
        for frame in itemFrames {
            stroke(rect: localRect(frame), lineWidth: 1)
        }
    }

    private func localRect(_ rect: CGRect) -> CGRect {
        CGRect(
            x: rect.minX - screenFrame.minX,
            y: rect.minY - screenFrame.minY,
            width: rect.width,
            height: rect.height
        )
    }

    private func stroke(rect: CGRect, lineWidth: CGFloat) {
        let path = NSBezierPath(rect: rect)
        path.lineWidth = lineWidth
        path.stroke()
    }
}
