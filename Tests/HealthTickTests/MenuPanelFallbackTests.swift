import XCTest
@testable import HealthTick

final class MenuPanelFallbackTests: XCTestCase {
    private let alert = CGRect(x: 1001, y: 659, width: 240, height: 387)

    func testHandoffWaitsForVisibleContent() {
        XCTAssertFalse(BreakOverlayManager.menuPanelHasContent(alpha: 0, size: alert.size))
        XCTAssertFalse(BreakOverlayManager.menuPanelHasContent(alpha: 1, size: .zero))
        XCTAssertTrue(BreakOverlayManager.menuPanelHasContent(alpha: 1, size: alert.size))
    }

    func testZeroOrUnchangedMeasurementKeepsExistingWindow() {
        XCTAssertNil(BreakOverlayManager.menuFallbackFrame(alert, contentHeight: 0))
        XCTAssertNil(BreakOverlayManager.menuFallbackFrame(alert, contentHeight: 387))
    }

    func testCountdownAndReturnStayUnderIcon() throws {
        var frame = alert
        for height: CGFloat in [368, 282, 426] {
            frame = try XCTUnwrap(BreakOverlayManager.menuFallbackFrame(frame, contentHeight: height))
            XCTAssertEqual(frame.maxY, alert.maxY)
            XCTAssertEqual(frame.midX, alert.midX)
            XCTAssertEqual(frame.height, height)
            XCTAssertEqual(frame.width, alert.width)
        }
    }
}
