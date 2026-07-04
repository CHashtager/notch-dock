import AppKit
import NotchDockCore

@main
struct NotchDockMain {
    private static var delegate: AppDelegate?

    @MainActor
    static func main() {
        DiagnosticLogger.log("main entered")
        let application = NSApplication.shared
        let appDelegate = AppDelegate()
        delegate = appDelegate

        application.delegate = appDelegate
        DiagnosticLogger.log("starting NSApplication.run")
        application.run()
    }
}
