import AppKit

/// Resolves a display icon for a scanned menu bar item: the owning app's
/// icon when it can be found, otherwise an SF Symbol guessed from the title.
@MainActor
public enum AppIconProvider {
    private static var cache: [String: NSImage] = [:]

    // Items hosted by these processes are system controls; their host app
    // icon (Control Center) is meaningless, so a symbol is used instead.
    private static let systemHosts: Set<String> = [
        "com.apple.controlcenter",
        "com.apple.systemuiserver"
    ]

    public static func icon(for item: MenuBarItemModel) -> NSImage? {
        let bundleID = item.id.sourceBundleIdentifier
        guard !systemHosts.contains(bundleID), bundleID.contains(".") else {
            return nil
        }

        if let cached = cache[bundleID] {
            return cached
        }

        var icon = NSRunningApplication
            .runningApplications(withBundleIdentifier: bundleID)
            .first?
            .icon

        if icon == nil,
           let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            icon = NSWorkspace.shared.icon(forFile: url.path)
        }

        if let icon {
            cache[bundleID] = icon
        }
        return icon
    }

    public static func symbolName(for item: MenuBarItemModel) -> String {
        let token = "\(item.title) \(item.appName ?? "")".lowercased()
        let mapping: [(keyword: String, symbol: String)] = [
            ("wi-fi", "wifi"),
            ("wifi", "wifi"),
            ("battery", "battery.75"),
            ("bluetooth", "dot.radiowaves.left.and.right"),
            ("sound", "speaker.wave.2.fill"),
            ("volume", "speaker.wave.2.fill"),
            ("display", "display"),
            ("screen", "display"),
            ("clock", "clock"),
            ("focus", "moon.fill"),
            ("spotlight", "magnifyingglass"),
            ("search", "magnifyingglass"),
            ("keyboard", "keyboard"),
            ("input", "keyboard"),
            ("vpn", "network.badge.shield.half.filled"),
            ("network", "network"),
            ("airplay", "airplayvideo"),
            ("time machine", "clock.arrow.circlepath"),
            ("music", "music.note"),
            ("now playing", "play.circle")
        ]
        for entry in mapping where token.contains(entry.keyword) {
            return entry.symbol
        }
        return "square.grid.2x2"
    }
}
