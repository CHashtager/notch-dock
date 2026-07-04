import AppKit
import SwiftUI

@MainActor
public final class DeveloperLauncherWindowController {
    // Hover is handled by the status item's drawer controller; a second
    // monitor here would open two overlapping panels in dev builds.
    private let drawerWindowController = DrawerWindowController(enableHoverMonitoring: false)
    private let permissionService = AccessibilityPermissionService()
    private var window: NSWindow?

    public init() {}

    public func show() {
        let window = ensureWindow()
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func ensureWindow() -> NSWindow {
        if let window {
            return window
        }

        let launcherView = DeveloperLauncherView(
            isAccessibilityTrusted: permissionService.isTrusted,
            openDrawer: { [weak self] in
                self?.drawerWindowController.show(relativeTo: nil)
            },
            requestAccessibility: { [weak self] in
                _ = self?.permissionService.requestPermissionPrompt()
            },
            openAccessibilitySettings: { [weak self] in
                self?.permissionService.openAccessibilitySettings()
            },
            recheckAccessibility: { [weak self] in
                let trusted = self?.permissionService.isTrusted ?? false
                DiagnosticLogger.log("Developer launcher Accessibility recheck: \(trusted)")
            },
            quit: {
                NSApp.terminate(nil)
            }
        )

        let window = NSWindow(
            contentRect: CGRect(x: 0, y: 0, width: 460, height: 260),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "NotchDock Developer Launcher"
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: launcherView)
        self.window = window
        return window
    }
}

private struct DeveloperLauncherView: View {
    let isAccessibilityTrusted: Bool
    let openDrawer: () -> Void
    let requestAccessibility: () -> Void
    let openAccessibilitySettings: () -> Void
    let recheckAccessibility: () -> Void
    let quit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 10) {
                Image(systemName: "rectangle.topthird.inset.filled")
                    .font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text("NotchDock")
                        .font(.headline)
                    Text("Developer launcher")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }

            Text("The menu bar item may be hidden behind the notch while we are developing. Use this window to open the drawer and request Accessibility access.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            HStack {
                Label(
                    isAccessibilityTrusted ? "Accessibility enabled" : "Accessibility not enabled",
                    systemImage: isAccessibilityTrusted ? "checkmark.seal.fill" : "lock.trianglebadge.exclamationmark"
                )
                .foregroundStyle(isAccessibilityTrusted ? .green : .orange)
                Spacer()
            }

            HStack(spacing: 10) {
                Button("Open Drawer", action: openDrawer)
                    .keyboardShortcut(.defaultAction)
                Button("Request Accessibility", action: requestAccessibility)
                Button("Recheck", action: recheckAccessibility)
                Button("Open Settings", action: openAccessibilitySettings)
                Spacer()
                Button("Quit", action: quit)
            }
        }
        .padding(22)
        .frame(width: 460, height: 260)
    }
}
