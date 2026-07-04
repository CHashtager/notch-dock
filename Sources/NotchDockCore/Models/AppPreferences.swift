import Foundation

public struct AppPreferences: Codable, Equatable {
    public var pinnedItemIDs: Set<MenuBarItemFingerprint>
    public var hiddenItemIDs: Set<MenuBarItemFingerprint>
    public var showOnlyNotchCandidates: Bool
    public var showPinnedItems: Bool
    public var showOnHover: Bool
    public var panelPosition: PanelPosition
    public var statusItemPlacement: StatusItemPlacement
    public var statusIconStyle: StatusIconStyle
    public var launchAtLogin: Bool
    public var showDebugFrames: Bool

    public init(
        pinnedItemIDs: Set<MenuBarItemFingerprint> = [],
        hiddenItemIDs: Set<MenuBarItemFingerprint> = [],
        showOnlyNotchCandidates: Bool = true,
        showPinnedItems: Bool = true,
        showOnHover: Bool = true,
        panelPosition: PanelPosition = .belowNotch,
        statusItemPlacement: StatusItemPlacement = .last,
        statusIconStyle: StatusIconStyle = .notch,
        launchAtLogin: Bool = false,
        showDebugFrames: Bool = false
    ) {
        self.pinnedItemIDs = pinnedItemIDs
        self.hiddenItemIDs = hiddenItemIDs
        self.showOnlyNotchCandidates = showOnlyNotchCandidates
        self.showPinnedItems = showPinnedItems
        self.showOnHover = showOnHover
        self.panelPosition = panelPosition
        self.statusItemPlacement = statusItemPlacement
        self.statusIconStyle = statusIconStyle
        self.launchAtLogin = launchAtLogin
        self.showDebugFrames = showDebugFrames
    }

    // Tolerant decoding so preferences saved by older builds keep working
    // when new keys are added.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = AppPreferences()

        pinnedItemIDs = try container.decodeIfPresent(
            Set<MenuBarItemFingerprint>.self, forKey: .pinnedItemIDs
        ) ?? defaults.pinnedItemIDs
        hiddenItemIDs = try container.decodeIfPresent(
            Set<MenuBarItemFingerprint>.self, forKey: .hiddenItemIDs
        ) ?? defaults.hiddenItemIDs
        showOnlyNotchCandidates = try container.decodeIfPresent(
            Bool.self, forKey: .showOnlyNotchCandidates
        ) ?? defaults.showOnlyNotchCandidates
        showPinnedItems = try container.decodeIfPresent(
            Bool.self, forKey: .showPinnedItems
        ) ?? defaults.showPinnedItems
        showOnHover = try container.decodeIfPresent(
            Bool.self, forKey: .showOnHover
        ) ?? defaults.showOnHover
        panelPosition = try container.decodeIfPresent(
            PanelPosition.self, forKey: .panelPosition
        ) ?? defaults.panelPosition
        statusItemPlacement = try container.decodeIfPresent(
            StatusItemPlacement.self, forKey: .statusItemPlacement
        ) ?? defaults.statusItemPlacement
        statusIconStyle = try container.decodeIfPresent(
            StatusIconStyle.self, forKey: .statusIconStyle
        ) ?? defaults.statusIconStyle
        launchAtLogin = try container.decodeIfPresent(
            Bool.self, forKey: .launchAtLogin
        ) ?? defaults.launchAtLogin
        showDebugFrames = try container.decodeIfPresent(
            Bool.self, forKey: .showDebugFrames
        ) ?? defaults.showDebugFrames
    }
}
