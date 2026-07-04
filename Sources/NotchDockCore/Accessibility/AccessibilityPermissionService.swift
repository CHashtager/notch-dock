import AppKit
import ApplicationServices
import Foundation

public final class AccessibilityPermissionService {
    public init() {}

    public var isTrusted: Bool {
        AXIsProcessTrustedWithOptions(nil)
    }

    public var isTranslocated: Bool {
        Bundle.main.bundlePath.contains("/AppTranslocation/")
    }

    @discardableResult
    public func requestPermissionPrompt() -> Bool {
        AXIsProcessTrustedWithOptions([
            kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true
        ] as CFDictionary)
    }

    public func openAccessibilitySettings() {
        guard let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") else {
            return
        }
        NSWorkspace.shared.open(url)
    }
}
