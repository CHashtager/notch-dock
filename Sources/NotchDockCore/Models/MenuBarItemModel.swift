import ApplicationServices
import CoreGraphics
import Foundation

public struct MenuBarItemModel: Identifiable {
    public let id: MenuBarItemFingerprint
    public let title: String
    public let appName: String?
    public let role: String?
    public let subrole: String?
    public let frame: CGRect
    public let isNotchCandidate: Bool
    public let isPinned: Bool
    public let isEnabled: Bool
    public let canPress: Bool
    public let debugDescription: String
    public let axElement: AXUIElement?

    public init(
        id: MenuBarItemFingerprint,
        title: String,
        appName: String?,
        role: String?,
        subrole: String?,
        frame: CGRect,
        isNotchCandidate: Bool,
        isPinned: Bool,
        isEnabled: Bool,
        canPress: Bool,
        debugDescription: String,
        axElement: AXUIElement?
    ) {
        self.id = id
        self.title = title
        self.appName = appName
        self.role = role
        self.subrole = subrole
        self.frame = frame
        self.isNotchCandidate = isNotchCandidate
        self.isPinned = isPinned
        self.isEnabled = isEnabled
        self.canPress = canPress
        self.debugDescription = debugDescription
        self.axElement = axElement
    }
}
