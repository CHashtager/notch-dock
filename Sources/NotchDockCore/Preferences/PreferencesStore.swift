import Combine
import Foundation

@MainActor
public final class PreferencesStore: ObservableObject {
    public static let shared = PreferencesStore()

    @Published public private(set) var preferences: AppPreferences

    private let defaults: UserDefaults
    private let key = "NotchDock.AppPreferences.v1"

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.preferences = Self.load(from: defaults, key: key)
    }

    public func setShowOnlyNotchCandidates(_ value: Bool) {
        preferences.showOnlyNotchCandidates = value
        save()
    }

    public func setShowPinnedItems(_ value: Bool) {
        preferences.showPinnedItems = value
        save()
    }

    public func setPanelPosition(_ value: PanelPosition) {
        preferences.panelPosition = value
        save()
    }

    public func setShowOnHover(_ value: Bool) {
        preferences.showOnHover = value
        save()
    }

    public func setStatusItemPlacement(_ value: StatusItemPlacement) {
        preferences.statusItemPlacement = value
        save()
    }

    public func setStatusIconStyle(_ value: StatusIconStyle) {
        preferences.statusIconStyle = value
        save()
    }

    public func setLaunchAtLogin(_ value: Bool) {
        preferences.launchAtLogin = value
        save()
    }

    public func setShowDebugFrames(_ value: Bool) {
        preferences.showDebugFrames = value
        save()
    }

    public func togglePinned(_ id: MenuBarItemFingerprint) {
        if preferences.pinnedItemIDs.contains(id) {
            preferences.pinnedItemIDs.remove(id)
        } else {
            preferences.pinnedItemIDs.insert(id)
        }
        save()
    }

    public func isPinned(_ id: MenuBarItemFingerprint) -> Bool {
        preferences.pinnedItemIDs.contains(id)
    }

    public func toggleHidden(_ id: MenuBarItemFingerprint) {
        if preferences.hiddenItemIDs.contains(id) {
            preferences.hiddenItemIDs.remove(id)
        } else {
            preferences.hiddenItemIDs.insert(id)
        }
        save()
    }

    public func isHidden(_ id: MenuBarItemFingerprint) -> Bool {
        preferences.hiddenItemIDs.contains(id)
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(preferences) else {
            return
        }
        defaults.set(data, forKey: key)
    }

    private static func load(from defaults: UserDefaults, key: String) -> AppPreferences {
        guard let data = defaults.data(forKey: key),
              let preferences = try? JSONDecoder().decode(AppPreferences.self, from: data) else {
            return AppPreferences()
        }
        return preferences
    }
}
