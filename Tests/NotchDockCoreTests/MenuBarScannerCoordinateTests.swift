import CoreGraphics
import XCTest
@testable import NotchDockCore

final class MenuBarScannerCoordinateTests: XCTestCase {
    // 1728×1117 MacBook Pro screen: an AX menu bar item at the top of the
    // screen (CG y = 0) must land at the top in AppKit coordinates too.
    func testAccessibilityFrameIsFlippedIntoAppKitCoordinates() {
        let primary = CGRect(x: 0, y: 0, width: 1728, height: 1117)
        let axItemFrame = CGRect(x: 700, y: 0, width: 40, height: 37)

        let flipped = MenuBarScanner.appKitRect(
            fromAccessibilityRect: axItemFrame,
            primaryScreenFrame: primary
        )

        XCTAssertEqual(flipped, CGRect(x: 700, y: 1080, width: 40, height: 37))
    }

    func testFlippedItemIntersectsNotchRect() {
        let primary = CGRect(x: 0, y: 0, width: 1728, height: 1117)
        // Notch rect as inferred by NotchGeometryService (AppKit coordinates).
        let notchRect = CGRect(x: 774, y: 1085, width: 180, height: 32)
        let axItemFrame = CGRect(x: 800, y: 0, width: 40, height: 37)

        let flipped = MenuBarScanner.appKitRect(
            fromAccessibilityRect: axItemFrame,
            primaryScreenFrame: primary
        )

        XCTAssertTrue(notchRect.insetBy(dx: -18, dy: -6).intersects(flipped))
        // The unflipped frame never intersects — the original bug.
        XCTAssertFalse(notchRect.insetBy(dx: -18, dy: -6).intersects(axItemFrame))
    }

    func testEmptyPrimaryScreenFrameLeavesRectUntouched() {
        let rect = CGRect(x: 10, y: 20, width: 30, height: 40)
        XCTAssertEqual(
            MenuBarScanner.appKitRect(fromAccessibilityRect: rect, primaryScreenFrame: .zero),
            rect
        )
    }
}
