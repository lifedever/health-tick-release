import XCTest
@testable import HealthTick

final class MenuDisplayTests: XCTestCase {
    private let main = CGRect(x: 0, y: 0, width: 1920, height: 1080)
    private let icon = CGRect(x: 1134, y: 1050, width: 34, height: 30)
    private let panel = CGRect(x: 840, y: 659, width: 240, height: 387)

    func testLastPanelWinsOverPrimaryStatusButtonOnEitherSideAndAboveOrBelow() {
        for (dx, dy): (CGFloat, CGFloat) in [(-1920, 0), (1920, 0), (0, 1080), (0, -1080)] {
            let other = main.offsetBy(dx: dx, dy: dy)
            let last = panel.offsetBy(dx: dx, dy: dy)
            let anchor = BreakOverlayManager.menuAnchor(last: last, icon: icon, screens: [main, other])
            XCTAssertEqual(anchor?.screen, other)
            XCTAssertEqual(anchor?.x, last.midX)
        }
    }

    func testReturningToMainUsesCurrentIconPosition() {
        let other = main.offsetBy(dx: -1920, dy: 0)
        let anchor = BreakOverlayManager.menuAnchor(last: panel, icon: icon, screens: [main, other])
        XCTAssertEqual(anchor?.screen, main)
        XCTAssertEqual(anchor?.x, icon.midX)
    }

    func testColdLaunchOrDisconnectedDisplayUsesIcon() {
        for last in [nil, .zero, panel.offsetBy(dx: -1920, dy: 0)] {
            let anchor = BreakOverlayManager.menuAnchor(last: last, icon: icon, screens: [main])
            XCTAssertEqual(anchor?.screen, main)
            XCTAssertEqual(anchor?.x, icon.midX)
        }
    }

    func testHiddenIconAndMissingAnchors() {
        let hidden = icon.offsetBy(dx: -5000, dy: 0)
        XCTAssertEqual(BreakOverlayManager.menuAnchor(last: panel, icon: hidden, screens: [main])?.x, panel.midX)
        XCTAssertNil(BreakOverlayManager.menuAnchor(last: nil, icon: hidden, screens: [main]))
    }
}
