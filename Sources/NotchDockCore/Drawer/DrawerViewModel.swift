import AppKit
import Combine
import Foundation

public enum DrawerMode {
    case items
    case customize
    case settings
}

@MainActor
public final class DrawerViewModel: ObservableObject {
    @Published public var mode: DrawerMode = .items
    @Published public private(set) var geometry: ScreenGeometrySnapshot = .unavailable
    @Published public private(set) var accessibilityTrusted = false
    @Published public private(set) var isAppTranslocated = false
    @Published public private(set) var detectedItems: [MenuBarItemModel] = []
    @Published public private(set) var visibleItems: [MenuBarItemModel] = []
    @Published public private(set) var lastMessage: String?
    @Published public private(set) var loginItemStatus: LoginItemStatus = .disabled

    public let preferencesStore: PreferencesStore

    public var onDebugOverlayUpdate: ((ScreenGeometrySnapshot, [MenuBarItemModel], Bool) -> Void)?

    private let geometryService: NotchGeometryService
    private let permissionService: AccessibilityPermissionService
    private let scanner: MenuBarScanner
    private let actionService: MenuBarActionService
    private let loginItemService: LoginItemService
    private weak var currentScreen: NSScreen?

    public init(
        preferencesStore: PreferencesStore? = nil,
        geometryService: NotchGeometryService = NotchGeometryService(),
        permissionService: AccessibilityPermissionService = AccessibilityPermissionService(),
        scanner: MenuBarScanner = MenuBarScanner(),
        actionService: MenuBarActionService = MenuBarActionService(),
        loginItemService: LoginItemService = LoginItemService()
    ) {
        self.preferencesStore = preferencesStore ?? PreferencesStore.shared
        self.geometryService = geometryService
        self.permissionService = permissionService
        self.scanner = scanner
        self.actionService = actionService
        self.loginItemService = loginItemService
        self.accessibilityTrusted = permissionService.isTrusted
        self.isAppTranslocated = permissionService.isTranslocated
        self.loginItemStatus = loginItemService.status
    }

    public func refresh(screen: NSScreen?) {
        if let screen {
            currentScreen = screen
        }
        geometry = geometryService.snapshot(for: screen)
        accessibilityTrusted = permissionService.isTrusted
        loginItemStatus = loginItemService.status

        guard accessibilityTrusted else {
            detectedItems = []
            applyFilters()
            lastMessage = "Accessibility permission is required before NotchDock can scan menu bar items."
            emitDebugOverlay()
            return
        }

        detectedItems = scanner.scan(
            notchRect: geometry.notchRect,
            pinnedIDs: preferencesStore.preferences.pinnedItemIDs,
            includeAppleSystemItems: false
        )

        for item in detectedItems {
            NSLog("NotchDock AX item: %@", item.debugDescription)
            DiagnosticLogger.log("AX item: \(item.debugDescription)")
        }

        applyFilters()
        lastMessage = detectedItems.isEmpty
            ? "No menu bar items were detected. \(scanner.lastDiagnostic)"
            : "Detected \(detectedItems.count) menu bar items."
        emitDebugOverlay()
    }

    public func refreshCurrentScreen() {
        refresh(screen: currentScreen ?? NSScreen.main)
    }

    public func requestAccessibilityPermission() {
        _ = permissionService.requestPermissionPrompt()
        recheckAccessibilityAndRefreshIfNeeded()
        lastMessage = accessibilityTrusted
            ? "Accessibility permission is enabled."
            : "macOS will ask for permission. You may need to enable NotchDock in Privacy & Security."
    }

    public func recheckAccessibilityAndRefreshIfNeeded() {
        let latestTrust = permissionService.isTrusted
        guard latestTrust != accessibilityTrusted else {
            return
        }

        DiagnosticLogger.log("Accessibility trust changed: \(latestTrust)")
        accessibilityTrusted = latestTrust

        if latestTrust {
            lastMessage = "Accessibility permission is enabled."
            refreshCurrentScreen()
        } else {
            detectedItems = []
            applyFilters()
        }
    }

    public func openAccessibilitySettings() {
        permissionService.openAccessibilitySettings()
    }

    public func press(_ item: MenuBarItemModel) {
        switch actionService.press(item) {
        case .success:
            lastMessage = "Activated \(item.title)."
        case .failure(let message):
            lastMessage = message
        }
    }

    public func togglePinned(_ item: MenuBarItemModel) {
        preferencesStore.togglePinned(item.id)
        detectedItems = detectedItems.map { existing in
            guard existing.id == item.id else {
                return existing
            }
            return MenuBarItemModel(
                id: existing.id,
                title: existing.title,
                appName: existing.appName,
                role: existing.role,
                subrole: existing.subrole,
                frame: existing.frame,
                isNotchCandidate: existing.isNotchCandidate,
                isPinned: preferencesStore.isPinned(existing.id),
                isEnabled: existing.isEnabled,
                canPress: existing.canPress,
                debugDescription: existing.debugDescription,
                axElement: existing.axElement
            )
        }
        applyFilters()
        emitDebugOverlay()
    }

    public func setShowOnlyNotchCandidates(_ value: Bool) {
        preferencesStore.setShowOnlyNotchCandidates(value)
        applyFilters()
    }

    public func showAllDetectedItems() {
        preferencesStore.setShowOnlyNotchCandidates(false)
        applyFilters()
        lastMessage = detectedItems.isEmpty
            ? "No detected items to show."
            : "Showing all \(detectedItems.count) detected items."
    }

    public func setShowPinnedItems(_ value: Bool) {
        preferencesStore.setShowPinnedItems(value)
        applyFilters()
    }

    public func toggleHidden(_ item: MenuBarItemModel) {
        preferencesStore.toggleHidden(item.id)
        applyFilters()
        lastMessage = preferencesStore.isHidden(item.id)
            ? "Hid \(item.title)."
            : "Unhid \(item.title)."
    }

    public func setShowOnHover(_ value: Bool) {
        preferencesStore.setShowOnHover(value)
    }

    public func setStatusItemPlacement(_ value: StatusItemPlacement) {
        preferencesStore.setStatusItemPlacement(value)
        lastMessage = value == .last
            ? "The NotchDock icon moves next to the clock."
            : "The NotchDock icon moves to the left of other status items."
    }

    public func setStatusIconStyle(_ value: StatusIconStyle) {
        preferencesStore.setStatusIconStyle(value)
    }

    public func setPanelPosition(_ value: PanelPosition) {
        preferencesStore.setPanelPosition(value)
    }

    public func setLaunchAtLogin(_ value: Bool) {
        let status = loginItemService.setEnabled(value)
        loginItemStatus = status
        switch status {
        case .enabled:
            preferencesStore.setLaunchAtLogin(true)
            lastMessage = "Launch at login is enabled."
        case .disabled:
            preferencesStore.setLaunchAtLogin(false)
            lastMessage = "Launch at login is disabled."
        case .requiresApproval:
            preferencesStore.setLaunchAtLogin(true)
            lastMessage = "Launch at login requires approval in System Settings."
        case .unavailable:
            preferencesStore.setLaunchAtLogin(false)
            lastMessage = "Launch at login is unavailable for this build."
        case .failed(let message):
            preferencesStore.setLaunchAtLogin(false)
            lastMessage = "Launch at login failed: \(message)"
        }
    }

    public func setShowDebugFrames(_ value: Bool) {
        preferencesStore.setShowDebugFrames(value)
        emitDebugOverlay()
    }

    private func applyFilters() {
        let preferences = preferencesStore.preferences
        let filtered = detectedItems.filter { item in
            if preferences.hiddenItemIDs.contains(item.id) {
                return false
            }
            if preferences.showPinnedItems, item.isPinned {
                return true
            }
            if preferences.showOnlyNotchCandidates {
                return item.isNotchCandidate
            }
            return true
        }
        visibleItems = filtered.sorted { lhs, rhs in
            if lhs.isNotchCandidate != rhs.isNotchCandidate {
                return lhs.isNotchCandidate
            }
            if lhs.isPinned != rhs.isPinned {
                return lhs.isPinned
            }
            return lhs.frame.minX < rhs.frame.minX
        }
    }

    private func emitDebugOverlay() {
        onDebugOverlayUpdate?(geometry, detectedItems, preferencesStore.preferences.showDebugFrames)
    }
}
