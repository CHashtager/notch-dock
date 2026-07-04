import AppKit
import Foundation

public struct EdgeInsetsSnapshot: Codable, Equatable {
    public let top: CGFloat
    public let left: CGFloat
    public let bottom: CGFloat
    public let right: CGFloat

    public init(top: CGFloat, left: CGFloat, bottom: CGFloat, right: CGFloat) {
        self.top = top
        self.left = left
        self.bottom = bottom
        self.right = right
    }

    public init(_ insets: NSEdgeInsets) {
        self.init(
            top: insets.top,
            left: insets.left,
            bottom: insets.bottom,
            right: insets.right
        )
    }
}

public struct ScreenGeometrySnapshot: Equatable {
    public let screenName: String
    public let screenFrame: CGRect
    public let visibleFrame: CGRect
    public let safeAreaInsets: EdgeInsetsSnapshot
    public let auxiliaryTopLeftArea: CGRect
    public let auxiliaryTopRightArea: CGRect
    public let notchRect: CGRect?

    public init(
        screenName: String,
        screenFrame: CGRect,
        visibleFrame: CGRect,
        safeAreaInsets: EdgeInsetsSnapshot,
        auxiliaryTopLeftArea: CGRect,
        auxiliaryTopRightArea: CGRect,
        notchRect: CGRect?
    ) {
        self.screenName = screenName
        self.screenFrame = screenFrame
        self.visibleFrame = visibleFrame
        self.safeAreaInsets = safeAreaInsets
        self.auxiliaryTopLeftArea = auxiliaryTopLeftArea
        self.auxiliaryTopRightArea = auxiliaryTopRightArea
        self.notchRect = notchRect
    }

    public static var unavailable: ScreenGeometrySnapshot {
        ScreenGeometrySnapshot(
            screenName: "No screen",
            screenFrame: .zero,
            visibleFrame: .zero,
            safeAreaInsets: EdgeInsetsSnapshot(top: 0, left: 0, bottom: 0, right: 0),
            auxiliaryTopLeftArea: .zero,
            auxiliaryTopRightArea: .zero,
            notchRect: nil
        )
    }
}
