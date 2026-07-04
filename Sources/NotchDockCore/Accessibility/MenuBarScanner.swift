import AppKit
import ApplicationServices
import CoreGraphics
import Foundation

public final class MenuBarScanner {
    public private(set) var lastDiagnostic = "Scanner has not run yet."

    // Control Center and SystemUIServer host Apple's own items and may run
    // with a prohibited activation policy, so they are always queried.
    private let appleSourceBundleIdentifiers: Set<String> = [
        "com.apple.systemuiserver",
        "com.apple.controlcenter"
    ]

    public init() {}

    public func scan(
        notchRect: CGRect?,
        pinnedIDs: Set<MenuBarItemFingerprint>,
        includeAppleSystemItems: Bool = false
    ) -> [MenuBarItemModel] {
        var collected: [MenuBarItemModel] = []
        var scannedApps = 0
        var sourcesWithExtras = 0

        for app in NSWorkspace.shared.runningApplications {
            guard shouldScan(app) else {
                continue
            }
            scannedApps += 1

            let root = AXUIElementCreateApplication(app.processIdentifier)
            AXUIElementSetMessagingTimeout(root, 0.25)

            guard let extrasBar = AXValueHelpers.elementAttribute(root, kAXExtrasMenuBarAttribute as CFString) else {
                continue
            }

            let children = AXValueHelpers.elementArrayAttribute(extrasBar, kAXChildrenAttribute as CFString)
            guard !children.isEmpty else {
                continue
            }

            sourcesWithExtras += 1
            let sourceID = app.bundleIdentifier ?? app.localizedName ?? "pid:\(app.processIdentifier)"
            let isAppleSource = sourceID.hasPrefix("com.apple.")
            DiagnosticLogger.log("AX extras source: \(sourceID) pid:\(app.processIdentifier) items:\(children.count)")

            for (itemIndex, child) in children.enumerated() {
                guard let model = makeModel(
                    element: child,
                    sourceBundleIdentifier: sourceID,
                    appName: app.localizedName,
                    notchRect: notchRect,
                    pinnedIDs: pinnedIDs,
                    itemIndex: itemIndex
                ) else {
                    continue
                }

                if !includeAppleSystemItems, isAppleSource, isLikelyAppleSystemItem(title: model.title) {
                    continue
                }

                collected.append(model)
            }
        }

        let unique = uniqueItems(collected)
        lastDiagnostic = "apps:\(scannedApps) | withExtras:\(sourcesWithExtras) | collected:\(collected.count) | unique:\(unique.count)"
        DiagnosticLogger.log("AX diagnostic: \(lastDiagnostic)")

        return unique
            .sorted { lhs, rhs in
                if lhs.frame.minX == rhs.frame.minX {
                    return lhs.frame.minY > rhs.frame.minY
                }
                return lhs.frame.minX < rhs.frame.minX
            }
    }

    private func shouldScan(_ app: NSRunningApplication) -> Bool {
        guard app.processIdentifier != ProcessInfo.processInfo.processIdentifier else {
            return false
        }

        if let bundleID = app.bundleIdentifier, appleSourceBundleIdentifiers.contains(bundleID) {
            return true
        }

        // Skip faceless helper processes (XPC services, daemons); status items
        // belong to regular or accessory apps.
        return app.activationPolicy != .prohibited
    }

    private func makeModel(
        element: AXUIElement,
        sourceBundleIdentifier: String,
        appName: String?,
        notchRect: CGRect?,
        pinnedIDs: Set<MenuBarItemFingerprint>,
        itemIndex: Int
    ) -> MenuBarItemModel? {
        let role = AXValueHelpers.stringAttribute(element, kAXRoleAttribute as CFString)
        let subrole = AXValueHelpers.stringAttribute(element, kAXSubroleAttribute as CFString)

        guard isLikelyMenuBarItem(role: role, subrole: subrole),
              let accessibilityFrame = AXValueHelpers.frame(of: element) else {
            return nil
        }

        let frame = Self.appKitRect(
            fromAccessibilityRect: accessibilityFrame,
            primaryScreenFrame: NSScreen.screens.first?.frame ?? .zero
        )

        let title = bestTitle(for: element, appName: appName, itemIndex: itemIndex)
        let fingerprint = fingerprint(
            sourceBundleIdentifier: sourceBundleIdentifier,
            title: title,
            role: role,
            subrole: subrole,
            frame: frame,
            itemIndex: itemIndex
        )
        let expandedNotch = notchRect?.insetBy(dx: -18, dy: -6)
        let isNotchCandidate = expandedNotch.map { $0.intersects(frame) } ?? false
        let isEnabled = AXValueHelpers.boolAttribute(element, kAXEnabledAttribute as CFString) ?? true
        let actions = AXValueHelpers.actionNames(element)
        let canPress = actions.contains(kAXPressAction as String)

        return MenuBarItemModel(
            id: fingerprint,
            title: title,
            appName: appName,
            role: role,
            subrole: subrole,
            frame: frame,
            isNotchCandidate: isNotchCandidate,
            isPinned: pinnedIDs.contains(fingerprint),
            isEnabled: isEnabled,
            canPress: canPress,
            debugDescription: debugDescription(
                title: title,
                appName: appName,
                role: role,
                subrole: subrole,
                frame: frame,
                canPress: canPress,
                actions: actions
            ),
            axElement: element
        )
    }

    // AX frames use CoreGraphics global coordinates (origin at the top-left
    // of the primary screen, y increasing downward), while the notch rect and
    // everything else in the app use AppKit screen coordinates (origin at the
    // bottom-left, y increasing upward). Without this flip no item can ever
    // intersect the notch rect.
    public static func appKitRect(
        fromAccessibilityRect rect: CGRect,
        primaryScreenFrame: CGRect
    ) -> CGRect {
        guard !primaryScreenFrame.isEmpty else {
            return rect
        }
        return CGRect(
            x: rect.minX,
            y: primaryScreenFrame.maxY - rect.maxY,
            width: rect.width,
            height: rect.height
        )
    }

    private func isLikelyMenuBarItem(role: String?, subrole: String?) -> Bool {
        let roleToken = role ?? ""
        let subroleToken = subrole ?? ""

        return roleToken == kAXMenuBarItemRole as String
            || roleToken == kAXButtonRole as String
            || subroleToken.localizedCaseInsensitiveContains("MenuExtra")
    }

    private func bestTitle(for element: AXUIElement, appName: String?, itemIndex: Int) -> String {
        let title = AXValueHelpers.stringAttribute(element, kAXTitleAttribute as CFString)
        let description = AXValueHelpers.stringAttribute(element, kAXDescriptionAttribute as CFString)
        let help = AXValueHelpers.stringAttribute(element, kAXHelpAttribute as CFString)

        for candidate in [title, description, help] {
            if let candidate,
               !candidate.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return candidate
            }
        }

        if let appName, !appName.isEmpty {
            return itemIndex == 0 ? appName : "\(appName) #\(itemIndex + 1)"
        }

        return "Menu item #\(itemIndex)"
    }

    private func fingerprint(
        sourceBundleIdentifier: String,
        title: String,
        role: String?,
        subrole: String?,
        frame: CGRect,
        itemIndex: Int
    ) -> MenuBarItemFingerprint {
        let titleToken = normalizedToken(title)
        let roleToken = normalizedToken([role, subrole].compactMap { $0 }.joined(separator: ":"))
        let frameBucket = [
            Int((frame.minX / 8).rounded()),
            Int((frame.minY / 8).rounded()),
            Int((frame.width / 4).rounded()),
            Int((frame.height / 4).rounded())
        ].map(String.init).joined(separator: ",")

        return MenuBarItemFingerprint(
            sourceBundleIdentifier: sourceBundleIdentifier,
            titleToken: titleToken,
            roleToken: roleToken,
            frameBucket: frameBucket,
            traversalIndex: itemIndex
        )
    }

    private func normalizedToken(_ value: String) -> String {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return "untitled"
        }
        return trimmed.lowercased()
    }

    private func isLikelyAppleSystemItem(title: String) -> Bool {
        let token = title.lowercased()
        let builtIns = [
            "wi-fi",
            "wifi",
            "battery",
            "clock",
            "control center",
            "focus",
            "siri",
            "spotlight",
            "notification center",
            "user switcher",
            "display",
            "sound",
            "bluetooth"
        ]
        return builtIns.contains { token.contains($0) }
    }

    private func debugDescription(
        title: String,
        appName: String?,
        role: String?,
        subrole: String?,
        frame: CGRect,
        canPress: Bool,
        actions: [String]
    ) -> String {
        let roundedFrame = "x:\(Int(frame.minX)) y:\(Int(frame.minY)) w:\(Int(frame.width)) h:\(Int(frame.height))"
        return [
            title,
            appName ?? "app:nil",
            role ?? "role:nil",
            subrole ?? "subrole:nil",
            roundedFrame,
            "canPress:\(canPress)",
            "actions:\(actions.joined(separator: ","))"
        ].joined(separator: " | ")
    }

    private func uniqueItems(_ items: [MenuBarItemModel]) -> [MenuBarItemModel] {
        var seen = Set<String>()
        var unique: [MenuBarItemModel] = []

        for item in items {
            let key = [
                item.id.sourceBundleIdentifier,
                String(Int(item.frame.minX.rounded())),
                String(Int(item.frame.minY.rounded())),
                String(Int(item.frame.width.rounded())),
                String(Int(item.frame.height.rounded())),
                item.title
            ].joined(separator: "|")

            if seen.insert(key).inserted {
                unique.append(item)
            }
        }

        return unique
    }
}
