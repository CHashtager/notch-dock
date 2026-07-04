import CoreGraphics
import XCTest
@testable import NotchDockCore

final class NotchGeometryServiceTests: XCTestCase {
    func testInfersNotchFromAuxiliaryTopAreas() {
        let rect = NotchGeometryService.inferredNotchRect(
            screenFrame: CGRect(x: 0, y: 0, width: 1728, height: 1117),
            safeAreaInsets: EdgeInsetsSnapshot(top: 74, left: 0, bottom: 0, right: 0),
            auxiliaryTopLeftArea: CGRect(x: 0, y: 1080, width: 800, height: 37),
            auxiliaryTopRightArea: CGRect(x: 928, y: 1080, width: 800, height: 37)
        )

        XCTAssertEqual(rect, CGRect(x: 800, y: 1080, width: 128, height: 37))
    }

    func testFallsBackToSafeAreaWhenAuxiliaryAreasAreEmpty() {
        let rect = NotchGeometryService.inferredNotchRect(
            screenFrame: CGRect(x: 0, y: 0, width: 1728, height: 1117),
            safeAreaInsets: EdgeInsetsSnapshot(top: 74, left: 0, bottom: 0, right: 0),
            auxiliaryTopLeftArea: .zero,
            auxiliaryTopRightArea: .zero
        )

        XCTAssertNotNil(rect)
        XCTAssertEqual(rect?.height, 74)
        XCTAssertEqual(rect?.midX, 864)
    }

    func testReturnsNilForNonNotchScreen() {
        let rect = NotchGeometryService.inferredNotchRect(
            screenFrame: CGRect(x: 0, y: 0, width: 1440, height: 900),
            safeAreaInsets: EdgeInsetsSnapshot(top: 0, left: 0, bottom: 0, right: 0),
            auxiliaryTopLeftArea: .zero,
            auxiliaryTopRightArea: .zero
        )

        XCTAssertNil(rect)
    }
}
