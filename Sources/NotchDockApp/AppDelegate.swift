import AppKit
import NotchDockCore

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItemController: StatusItemController?
    private var developerLauncherWindowController: DeveloperLauncherWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        DiagnosticLogger.log("applicationDidFinishLaunching")

        if Self.isMenuBarOnlyBuild {
            NSApp.setActivationPolicy(.accessory)
            DiagnosticLogger.log("activation policy: accessory")
        } else {
            NSApp.setActivationPolicy(.regular)
            DiagnosticLogger.log("activation policy: regular")
        }

        statusItemController = StatusItemController()
        statusItemController?.showInitialDrawerAndRequestAccessibilityIfNeeded()

        if !Self.isMenuBarOnlyBuild {
            developerLauncherWindowController = DeveloperLauncherWindowController()
            developerLauncherWindowController?.show()
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        DiagnosticLogger.log("applicationWillTerminate")
        statusItemController = nil
        developerLauncherWindowController = nil
    }

    private static var isMenuBarOnlyBuild: Bool {
        Bundle.main.object(forInfoDictionaryKey: "LSUIElement") as? Bool == true
    }
}
