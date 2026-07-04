import AppKit
import SwiftUI

@MainActor
public final class DrawerWindowController {
    private let panelWidth: CGFloat = 380
    private let geometryService = NotchGeometryService()
    private let viewModel: DrawerViewModel
    private let debugOverlayController = DebugFrameOverlayController()
    private var panel: FloatingPanel?
    private var lastContentHeight: CGFloat = 360

    /// Set by StatusItemController so the panel can anchor to the icon and
    /// hover can fall back to it on screens without a notch.
    public var statusButtonProvider: (() -> NSStatusBarButton?)?

    private var globalMouseMonitor: Any?
    private var localMouseMonitor: Any?
    private var screenChangeObserver: NSObjectProtocol?
    private var cachedHoverZone: CGRect??
    private var openedByHover = false
    private var lastManualCloseAt = Date.distantPast

    public init(viewModel: DrawerViewModel? = nil, enableHoverMonitoring: Bool = true) {
        self.viewModel = viewModel ?? DrawerViewModel(preferencesStore: PreferencesStore.shared)
        self.viewModel.onDebugOverlayUpdate = { [weak self] geometry, items, shouldShow in
            self?.updateDebugOverlay(geometry: geometry, items: items, shouldShow: shouldShow)
        }
        if enableHoverMonitoring {
            startHoverMonitoring()
        }
        screenChangeObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.cachedHoverZone = nil
            }
        }
    }

    public func toggle(relativeTo statusButton: NSStatusBarButton?) {
        if let panel, panel.isVisible {
            lastManualCloseAt = Date()
            close()
            return
        }

        show(relativeTo: statusButton)
    }

    public func show(relativeTo statusButton: NSStatusBarButton?, activate: Bool = true) {
        openedByHover = false
        presentPanel(relativeTo: statusButton, activate: activate)
    }

    public func close() {
        openedByHover = false
        guard let panel, panel.isVisible else {
            debugOverlayController.hide()
            return
        }

        let finalFrame = panel.frame.offsetBy(dx: 0, dy: -6)
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.10
            context.timingFunction = CAMediaTimingFunction(name: .easeIn)
            panel.animator().alphaValue = 0
            panel.animator().setFrame(finalFrame, display: true)
        } completionHandler: {
            panel.orderOut(nil)
            panel.alphaValue = 1
        }
        debugOverlayController.hide()
    }

    // MARK: - Presentation

    private func presentPanel(relativeTo statusButton: NSStatusBarButton?, activate: Bool) {
        let screen = statusButton?.window?.screen ?? NSScreen.main
        // Always reopen on the items grid, not whatever view was last used.
        viewModel.mode = .items
        viewModel.refresh(screen: screen)

        let panel = ensurePanel()
        let finalFrame = CGRect(
            origin: panelOrigin(statusButton: statusButton, screen: screen),
            size: panelSize
        )
        let startFrame = finalFrame.offsetBy(dx: 0, dy: -6)

        panel.alphaValue = 0
        panel.setFrame(startFrame, display: true)
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.14
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1
            panel.animator().setFrame(finalFrame, display: true)
        }
        if activate {
            NSApp.activate(ignoringOtherApps: false)
        }
    }

    private var panelSize: CGSize {
        CGSize(width: panelWidth, height: lastContentHeight)
    }

    private func ensurePanel() -> FloatingPanel {
        if let panel {
            return panel
        }

        let panel = FloatingPanel(
            contentRect: CGRect(origin: .zero, size: panelSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        // Without key status, switching views cannot move keyboard focus onto
        // a control and draw a focus ring around it.
        panel.becomesKeyOnlyIfNeeded = true
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .transient, .fullScreenAuxiliary]
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.contentView = NSHostingView(
            rootView: DrawerView(viewModel: viewModel) { [weak self] height in
                self?.applyContentHeight(height)
            }
        )
        self.panel = panel
        return panel
    }

    // Content drives the panel height; keep the top edge anchored so the
    // panel grows downward from the notch.
    private func applyContentHeight(_ height: CGFloat) {
        let clamped = min(max(height, 120), 640)
        guard abs(clamped - lastContentHeight) > 1 else {
            return
        }
        lastContentHeight = clamped

        guard let panel, panel.isVisible else {
            return
        }
        var frame = panel.frame
        let top = frame.maxY
        frame.size.height = clamped
        frame.origin.y = top - clamped
        panel.setFrame(frame, display: true)
    }

    private func panelOrigin(statusButton: NSStatusBarButton?, screen: NSScreen?) -> CGPoint {
        let snapshot = geometryService.snapshot(for: screen)
        let statusRect = statusButton.flatMap { button -> CGRect? in
            guard let window = button.window else {
                return nil
            }
            return window.convertToScreen(button.convert(button.bounds, to: nil))
        }

        return geometryService.drawerOrigin(
            forPanelSize: panelSize,
            snapshot: snapshot,
            statusItemRect: statusRect,
            position: viewModel.preferencesStore.preferences.panelPosition
        )
    }

    // MARK: - Hover

    private func startHoverMonitoring() {
        let events: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDown, .rightMouseDown]
        globalMouseMonitor = NSEvent.addGlobalMonitorForEvents(matching: events) { [weak self] event in
            MainActor.assumeIsolated {
                if event.type == .mouseMoved {
                    self?.handleMouseMoved()
                } else {
                    self?.handleOutsideClick()
                }
            }
        }
        localMouseMonitor = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved]) { [weak self] event in
            MainActor.assumeIsolated {
                self?.handleMouseMoved()
            }
            return event
        }
    }

    // Clicks in other applications dismiss the panel (it no longer relies on
    // hidesOnDeactivate, which would also hide hover-opened panels).
    private func handleOutsideClick() {
        guard let panel, panel.isVisible else {
            return
        }
        if !panel.frame.contains(NSEvent.mouseLocation) {
            lastManualCloseAt = Date()
            close()
        }
    }

    private func handleMouseMoved() {
        guard viewModel.preferencesStore.preferences.showOnHover else {
            return
        }

        let location = NSEvent.mouseLocation

        if let panel, panel.isVisible {
            guard openedByHover, let zone = hoverZone else {
                return
            }
            let closeRegion = panel.frame.union(zone).insetBy(dx: -24, dy: -24)
            if !closeRegion.contains(location) {
                close()
            }
            return
        }

        // A brief grace period so the panel does not immediately reopen
        // when the user dismisses it while the cursor is still at the notch.
        guard Date().timeIntervalSince(lastManualCloseAt) > 0.6 else {
            return
        }

        if let zone = hoverZone, zone.contains(location) {
            openedByHover = true
            presentPanel(relativeTo: statusButtonProvider?(), activate: false)
        }
    }

    private var hoverZone: CGRect? {
        if let cachedHoverZone {
            return cachedHoverZone
        }
        let zone = computeHoverZone()
        cachedHoverZone = zone
        return zone
    }

    private func computeHoverZone() -> CGRect? {
        for screen in NSScreen.screens {
            if let notchRect = geometryService.snapshot(for: screen).notchRect {
                return notchRect.insetBy(dx: -24, dy: -2)
            }
        }

        // No notch anywhere (e.g. external display): hover over the status
        // item itself opens the panel instead.
        guard let button = statusButtonProvider?(), let window = button.window else {
            return nil
        }
        return window
            .convertToScreen(button.convert(button.bounds, to: nil))
            .insetBy(dx: -6, dy: 0)
    }

    private func updateDebugOverlay(
        geometry: ScreenGeometrySnapshot,
        items: [MenuBarItemModel],
        shouldShow: Bool
    ) {
        if shouldShow {
            debugOverlayController.show(geometry: geometry, items: items)
        } else {
            debugOverlayController.hide()
        }
    }
}
