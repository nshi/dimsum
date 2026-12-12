import XCTest
import CoreGraphics
@testable import Dimsum

final class WindowEnumeratorTests: XCTestCase {

    func testParseValidWindowInfo() {
        let enumerator = WindowEnumerator()
        let bounds: [String: CGFloat] = ["X": 100, "Y": 200, "Width": 800, "Height": 600]
        let dict: [CFString: Any] = [
            kCGWindowNumber: CGWindowID(42),
            kCGWindowOwnerPID: pid_t(999),
            kCGWindowOwnerName: "TestApp",
            kCGWindowBounds: bounds,
            kCGWindowLayer: 0,
            kCGWindowAlpha: CGFloat(1.0),
        ]

        let info = enumerator.parseWindowInfo(from: dict)
        XCTAssertNotNil(info)
        XCTAssertEqual(info?.windowID, 42)
        XCTAssertEqual(info?.ownerPID, 999)
        XCTAssertEqual(info?.ownerName, "TestApp")
        XCTAssertEqual(info?.layer, 0)
        XCTAssertEqual(info?.isAlwaysOnTop, false)
    }

    func testParseAlwaysOnTopWindowForRegularApp() {
        let enumerator = WindowEnumerator(isRegularApp: { $0 == 999 })
        let bounds: [String: CGFloat] = ["X": 100, "Y": 200, "Width": 400, "Height": 300]
        let dict: [CFString: Any] = [
            kCGWindowNumber: CGWindowID(77),
            kCGWindowOwnerPID: pid_t(999),
            kCGWindowOwnerName: "Zoom",
            kCGWindowBounds: bounds,
            kCGWindowLayer: Int(CGWindowLevelForKey(.floatingWindow)),
            kCGWindowAlpha: CGFloat(1.0),
        ]

        let info = enumerator.parseWindowInfo(from: dict)
        XCTAssertNotNil(info)
        XCTAssertEqual(info?.isAlwaysOnTop, true)
    }

    func testFilterAlwaysOnTopWindowForAccessoryApp() {
        let enumerator = WindowEnumerator(isRegularApp: { _ in false })
        let bounds: [String: CGFloat] = ["X": 100, "Y": 200, "Width": 276, "Height": 190]
        let dict: [CFString: Any] = [
            kCGWindowNumber: CGWindowID(78),
            kCGWindowOwnerPID: pid_t(2667),
            kCGWindowOwnerName: "DesktopPet",
            kCGWindowBounds: bounds,
            kCGWindowLayer: Int(CGWindowLevelForKey(.floatingWindow)),
            kCGWindowAlpha: CGFloat(1.0),
        ]

        let info = enumerator.parseWindowInfo(from: dict)
        XCTAssertNil(info, "Floating windows from accessory/background apps should be ignored")
    }

    func testFilterHighLayerWindowForRegularApp() {
        let enumerator = WindowEnumerator(isRegularApp: { _ in true })
        let bounds: [String: CGFloat] = ["X": 100, "Y": 200, "Width": 440, "Height": 240]
        let dict: [CFString: Any] = [
            kCGWindowNumber: CGWindowID(79),
            kCGWindowOwnerPID: pid_t(843),
            kCGWindowOwnerName: "Granola",
            kCGWindowBounds: bounds,
            kCGWindowLayer: 1002,
            kCGWindowAlpha: CGFloat(1.0),
        ]

        let info = enumerator.parseWindowInfo(from: dict)
        XCTAssertNil(info, "System/screen-saver layer windows should be ignored even for regular apps")
    }

    func testFilterInvisibleAlwaysOnTopWindow() {
        let enumerator = WindowEnumerator(isRegularApp: { _ in true })
        let zeroAlpha: [CFString: Any] = [
            kCGWindowNumber: CGWindowID(80),
            kCGWindowOwnerPID: pid_t(999),
            kCGWindowBounds: ["X": 0, "Y": 0, "Width": 400, "Height": 300] as [String: CGFloat],
            kCGWindowLayer: Int(CGWindowLevelForKey(.floatingWindow)),
            kCGWindowAlpha: CGFloat(0.0),
        ]
        let tinyBounds: [CFString: Any] = [
            kCGWindowNumber: CGWindowID(81),
            kCGWindowOwnerPID: pid_t(999),
            kCGWindowBounds: ["X": 0, "Y": 0, "Width": 1, "Height": 1] as [String: CGFloat],
            kCGWindowLayer: Int(CGWindowLevelForKey(.floatingWindow)),
            kCGWindowAlpha: CGFloat(1.0),
        ]

        XCTAssertNil(enumerator.parseWindowInfo(from: zeroAlpha))
        XCTAssertNil(enumerator.parseWindowInfo(from: tinyBounds))
    }

    func testParsePIPAgentWindow() {
        let enumerator = WindowEnumerator(isRegularApp: { _ in false })
        let bounds: [String: CGFloat] = ["X": 100, "Y": 200, "Width": 480, "Height": 270]
        let dict: [CFString: Any] = [
            kCGWindowNumber: CGWindowID(82),
            kCGWindowOwnerPID: pid_t(500),
            kCGWindowOwnerName: "PIPAgent",
            kCGWindowBounds: bounds,
            kCGWindowLayer: 25,
            kCGWindowAlpha: CGFloat(1.0),
        ]

        let info = enumerator.parseWindowInfo(from: dict)
        XCTAssertNotNil(info)
        XCTAssertEqual(info?.isAlwaysOnTop, true)
    }

    func testFilterNonZeroLayer() {
        let enumerator = WindowEnumerator()
        let bounds: [String: CGFloat] = ["X": 0, "Y": 0, "Width": 100, "Height": 100]
        let dict: [CFString: Any] = [
            kCGWindowNumber: CGWindowID(1),
            kCGWindowOwnerPID: pid_t(100),
            kCGWindowBounds: bounds,
            kCGWindowLayer: 25,
        ]

        let info = enumerator.parseWindowInfo(from: dict)
        XCTAssertNil(info, "Non-zero layer windows should be filtered out")
    }

    func testFilterOwnProcess() {
        let enumerator = WindowEnumerator()
        let ownPID = ProcessInfo.processInfo.processIdentifier
        let bounds: [String: CGFloat] = ["X": 0, "Y": 0, "Width": 100, "Height": 100]
        let dict: [CFString: Any] = [
            kCGWindowNumber: CGWindowID(1),
            kCGWindowOwnerPID: ownPID,
            kCGWindowBounds: bounds,
            kCGWindowLayer: 0,
        ]

        let info = enumerator.parseWindowInfo(from: dict)
        XCTAssertNil(info, "Own process windows should be filtered out")
    }

    func testMissingBoundsReturnsNil() {
        let enumerator = WindowEnumerator()
        let dict: [CFString: Any] = [
            kCGWindowNumber: CGWindowID(1),
            kCGWindowOwnerPID: pid_t(100),
            kCGWindowLayer: 0,
        ]

        let info = enumerator.parseWindowInfo(from: dict)
        XCTAssertNil(info)
    }
}
