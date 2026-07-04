import AppKit
import Combine

@MainActor
public final class StatusItemController: NSObject {
    // One autosave name per placement: when an item is removed the system
    // asynchronously writes its last position back to its autosave key, which
    // would overwrite a freshly seeded value under a shared name.
    private static func autosaveName(for placement: StatusItemPlacement) -> String {
        "NotchDockStatusItem-\(placement.rawValue)"
    }

    private var statusItem: NSStatusItem
    private let drawerWindowController: DrawerWindowController
    private let permissionService: AccessibilityPermissionService
    private let preferencesStore: PreferencesStore
    private var cancellables: Set<AnyCancellable> = []
    private var didRetryPlacement = false

    public override init() {
        self.preferencesStore = PreferencesStore.shared
        let placement = preferencesStore.preferences.statusItemPlacement
        Self.seedPreferredPosition(placement)
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        self.drawerWindowController = DrawerWindowController()
        self.permissionService = AccessibilityPermissionService()
        super.init()
        statusItem.autosaveName = Self.autosaveName(for: placement)
        configureStatusItem()
        drawerWindowController.statusButtonProvider = { [weak self] in
            self?.statusItem.button
        }
        observePreferences()
        DiagnosticLogger.log("status item configured")
    }

    private func observePreferences() {
        preferencesStore.$preferences
            .map(\.statusIconStyle)
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] style in
                self?.applyIcon(style)
            }
            .store(in: &cancellables)

        preferencesStore.$preferences
            .map(\.statusItemPlacement)
            .removeDuplicates()
            .dropFirst()
            .sink { [weak self] placement in
                self?.rebuildStatusItem(placement: placement)
            }
            .store(in: &cancellables)
    }

    private func configureStatusItem() {
        guard let button = statusItem.button else {
            return
        }

        applyIcon(preferencesStore.preferences.statusIconStyle)
        button.toolTip = "NotchDock"

        button.target = self
        button.action = #selector(toggleDrawer)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }

    private func applyIcon(_ style: StatusIconStyle) {
        guard let button = statusItem.button else {
            return
        }

        if let symbolName = style.symbolName,
           let image = NSImage(systemSymbolName: symbolName, accessibilityDescription: "NotchDock") {
            image.isTemplate = true
            button.image = image
            button.title = ""
        } else if style == .appIcon, let appIcon = NSApp.applicationIconImage {
            let size = NSSize(width: 18, height: 18)
            let resized = NSImage(size: size, flipped: false) { rect in
                appIcon.draw(in: rect)
                return true
            }
            resized.isTemplate = false
            button.image = resized
            button.title = ""
        } else {
            button.image = nil
            button.title = "ND"
            button.font = .boldSystemFont(ofSize: 12)
        }
    }

    // Recreating the item is the only supported way to move it: the system
    // reads the seeded preferred position (distance from the right screen
    // edge) when an item with our autosave name is created.
    private func rebuildStatusItem(placement: StatusItemPlacement) {
        NSStatusBar.system.removeStatusItem(statusItem)
        // Give the system a runloop tick to finish tearing down the removed
        // item before the replacement reads its seeded position.
        DispatchQueue.main.async { [weak self] in
            guard let self else {
                return
            }
            Self.seedPreferredPosition(placement)
            self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
            self.statusItem.autosaveName = Self.autosaveName(for: placement)
            self.configureStatusItem()
            DiagnosticLogger.log("status item rebuilt at placement: \(placement.rawValue)")

            self.didRetryPlacement = false
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
                self?.recoverIfOffscreen(placement: placement)
            }
        }
    }

    // Mid-session the system honors the seeded position literally instead of
    // clamping it into the visible bar (clamping only happens at launch), so
    // an unlucky value can strand the icon off-screen. Detect that and fall
    // back to a spot that is always visible.
    private func recoverIfOffscreen(placement: StatusItemPlacement) {
        guard !didRetryPlacement,
              let window = statusItem.button?.window,
              let screen = NSScreen.screens.first else {
            return
        }

        let frame = window.frame
        let visible = frame.maxX > screen.frame.minX + 1 && frame.minX < screen.frame.maxX - 1
        guard !visible else {
            return
        }

        didRetryPlacement = true
        DiagnosticLogger.log("status item off-screen at \(frame), retrying placement")
        NSStatusBar.system.removeStatusItem(statusItem)
        let key = "NSStatusItem Preferred Position \(Self.autosaveName(for: placement))"
        let fallback: CGFloat = placement == .first ? screen.frame.width * 0.35 : 24
        UserDefaults.standard.set(fallback, forKey: key)
        DispatchQueue.main.async { [weak self] in
            guard let self else {
                return
            }
            self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
            self.statusItem.autosaveName = Self.autosaveName(for: placement)
            self.configureStatusItem()
        }
    }

    private static func seedPreferredPosition(_ placement: StatusItemPlacement) {
        let key = "NSStatusItem Preferred Position \(autosaveName(for: placement))"
        switch placement {
        case .last:
            UserDefaults.standard.set(24, forKey: key)
        case .first:
            UserDefaults.standard.set(firstPlacementDistanceFromRight(), forKey: key)
        }
    }

    // Distance from the right screen edge that lands the icon just left of
    // the notch — leftmost of the status items while staying on-screen.
    private static func firstPlacementDistanceFromRight() -> CGFloat {
        guard let screen = NSScreen.screens.first else {
            return 900
        }
        let width = screen.frame.width
        let targetLeftEdge: CGFloat
        if let notchRect = NotchGeometryService().snapshot(for: screen).notchRect {
            targetLeftEdge = notchRect.minX - 40
        } else {
            targetLeftEdge = width * 0.55
        }
        return (width - targetLeftEdge).rounded()
    }

    public func showInitialDrawerAndRequestAccessibilityIfNeeded() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in
            guard let self else {
                return
            }

            DiagnosticLogger.log("showing initial drawer")
            self.drawerWindowController.show(relativeTo: self.statusItem.button)

            if !self.permissionService.isTrusted {
                DiagnosticLogger.log("requesting Accessibility permission")
                self.permissionService.requestPermissionPrompt()
            } else {
                DiagnosticLogger.log("Accessibility already trusted")
            }
        }
    }

    @objc private func toggleDrawer() {
        drawerWindowController.toggle(relativeTo: statusItem.button)
    }
}
