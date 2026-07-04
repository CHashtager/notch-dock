import AppKit
import Foundation

public struct NotchGeometryService {
    public init() {}

    public func snapshot(for screen: NSScreen?) -> ScreenGeometrySnapshot {
        guard let screen else {
            return .unavailable
        }

        let auxiliaryTopLeftArea = screen.auxiliaryTopLeftArea ?? .zero
        let auxiliaryTopRightArea = screen.auxiliaryTopRightArea ?? .zero

        let notchRect = Self.inferredNotchRect(
            screenFrame: screen.frame,
            safeAreaInsets: EdgeInsetsSnapshot(screen.safeAreaInsets),
            auxiliaryTopLeftArea: auxiliaryTopLeftArea,
            auxiliaryTopRightArea: auxiliaryTopRightArea
        )

        return ScreenGeometrySnapshot(
            screenName: screen.localizedName,
            screenFrame: screen.frame,
            visibleFrame: screen.visibleFrame,
            safeAreaInsets: EdgeInsetsSnapshot(screen.safeAreaInsets),
            auxiliaryTopLeftArea: auxiliaryTopLeftArea,
            auxiliaryTopRightArea: auxiliaryTopRightArea,
            notchRect: notchRect
        )
    }

    public static func inferredNotchRect(
        screenFrame: CGRect,
        safeAreaInsets: EdgeInsetsSnapshot,
        auxiliaryTopLeftArea: CGRect,
        auxiliaryTopRightArea: CGRect
    ) -> CGRect? {
        if !auxiliaryTopLeftArea.isEmpty,
           !auxiliaryTopRightArea.isEmpty,
           auxiliaryTopLeftArea.maxX < auxiliaryTopRightArea.minX {
            let minY = min(auxiliaryTopLeftArea.minY, auxiliaryTopRightArea.minY)
            let maxY = max(auxiliaryTopLeftArea.maxY, auxiliaryTopRightArea.maxY)
            return CGRect(
                x: auxiliaryTopLeftArea.maxX,
                y: minY,
                width: auxiliaryTopRightArea.minX - auxiliaryTopLeftArea.maxX,
                height: maxY - minY
            ).integral
        }

        guard safeAreaInsets.top > 0 else {
            return nil
        }

        let fallbackWidth = min(max(screenFrame.width * 0.13, 120), 220)
        return CGRect(
            x: screenFrame.midX - fallbackWidth / 2,
            y: screenFrame.maxY - safeAreaInsets.top,
            width: fallbackWidth,
            height: safeAreaInsets.top
        ).integral
    }

    public func drawerOrigin(
        forPanelSize panelSize: CGSize,
        snapshot: ScreenGeometrySnapshot,
        statusItemRect: CGRect?,
        position: PanelPosition
    ) -> CGPoint {
        let anchorRect: CGRect

        switch position {
        case .belowNotch:
            anchorRect = snapshot.notchRect ?? statusItemRect ?? topCenterAnchor(in: snapshot.screenFrame)
        case .belowStatusItem:
            anchorRect = statusItemRect ?? snapshot.notchRect ?? topCenterAnchor(in: snapshot.screenFrame)
        }

        let proposed = CGPoint(
            x: anchorRect.midX - panelSize.width / 2,
            y: anchorRect.minY - panelSize.height - 8
        )

        return clamp(origin: proposed, size: panelSize, to: snapshot.visibleFrame)
    }

    private func topCenterAnchor(in frame: CGRect) -> CGRect {
        CGRect(x: frame.midX - 1, y: frame.maxY - 24, width: 2, height: 24)
    }

    private func clamp(origin: CGPoint, size: CGSize, to visibleFrame: CGRect) -> CGPoint {
        CGPoint(
            x: min(max(origin.x, visibleFrame.minX + 8), visibleFrame.maxX - size.width - 8),
            y: min(max(origin.y, visibleFrame.minY + 8), visibleFrame.maxY - size.height - 8)
        )
    }
}
