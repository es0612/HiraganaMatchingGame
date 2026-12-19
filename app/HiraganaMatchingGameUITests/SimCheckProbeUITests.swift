import XCTest

// Simulator Check の動作確認用の一時テスト。main には入れない。
final class SimCheckProbeUITests: XCTestCase {
    func testCaptureHome() throws {
        let app = XCUIApplication()
        app.launchArguments = ["UI_TESTING"]
        app.launch()
        XCTAssertTrue(app.buttons.firstMatch.waitForExistence(timeout: 15))
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "home"
        shot.lifetime = .keepAlways
        add(shot)
    }
}
