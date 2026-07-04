import XCTest
@testable import NotchDockCore

final class AppPreferencesCodableTests: XCTestCase {
    func testDecodingLegacyPayloadWithoutNewKeysUsesDefaults() throws {
        let legacyJSON = """
        {
            "pinnedItemIDs": [],
            "showOnlyNotchCandidates": false,
            "showPinnedItems": true,
            "panelPosition": "belowStatusItem",
            "launchAtLogin": true,
            "showDebugFrames": false
        }
        """

        let decoded = try JSONDecoder().decode(
            AppPreferences.self,
            from: Data(legacyJSON.utf8)
        )

        XCTAssertFalse(decoded.showOnlyNotchCandidates)
        XCTAssertTrue(decoded.launchAtLogin)
        XCTAssertEqual(decoded.panelPosition, .belowStatusItem)
        // New keys fall back to defaults.
        XCTAssertTrue(decoded.hiddenItemIDs.isEmpty)
        XCTAssertTrue(decoded.showOnHover)
        XCTAssertEqual(decoded.statusItemPlacement, .last)
        XCTAssertEqual(decoded.statusIconStyle, .notch)
    }

    func testRoundTripKeepsNewFields() throws {
        var preferences = AppPreferences()
        preferences.showOnHover = false
        preferences.statusItemPlacement = .first
        preferences.statusIconStyle = .appIcon
        preferences.hiddenItemIDs = [
            MenuBarItemFingerprint(
                sourceBundleIdentifier: "com.example.app",
                titleToken: "example",
                roleToken: "axmenubaritem",
                frameBucket: "1,2,3,4",
                traversalIndex: 0
            )
        ]

        let data = try JSONEncoder().encode(preferences)
        let decoded = try JSONDecoder().decode(AppPreferences.self, from: data)

        XCTAssertEqual(decoded, preferences)
    }
}
