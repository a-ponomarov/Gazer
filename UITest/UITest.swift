
import XCTest

@MainActor
final class UITest: XCTestCase {

  override func setUpWithError() throws {
    continueAfterFailure = false
  }

  func testUnsupportedDeviceShowsFallback() {
    let app = launchApp(with: "-uiTestUnsupportedDevice")

    let title = app.staticTexts["Face tracking unsupported"]
    XCTAssertTrue(title.waitForExistence(timeout: 5))
    XCTAssertTrue(
      app.staticTexts["This device does not support AR face tracking with the TrueDepth camera."].exists
    )
  }

  func testCameraPermissionDeniedShowsOpenSettings() {
    let app = launchApp(with: "-uiTestCameraDenied")

    let title = app.staticTexts["Camera permission required"]
    XCTAssertTrue(title.waitForExistence(timeout: 5))
    XCTAssertTrue(app.buttons["Open Settings"].exists)
  }

  func testMicrophonePermissionDeniedShowsOpenSettings() {
    let app = launchApp(with: "-uiTestMicDenied")

    let title = app.staticTexts["Microphone permission required"]
    XCTAssertTrue(title.waitForExistence(timeout: 5))
    XCTAssertTrue(app.buttons["Open Settings"].exists)
  }

  func testMissingVideoShowsRecoveryView() {
    let app = launchApp(with: "-uiTestMissingVideo")

    let title = app.staticTexts["Video file unavailable"]
    XCTAssertTrue(title.waitForExistence(timeout: 10))
    XCTAssertTrue(app.buttons["Delete journal"].firstMatch.exists)
  }

  func testAnalysisUnavailableShowsStatus() {
    let app = launchApp(with: "-uiTestAnalysisUnavailable")

    let status = app.staticTexts["Speech patterns unavailable"]
    XCTAssertTrue(status.waitForExistence(timeout: 10))
  }

  private func launchApp(with launchArgument: String) -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments.append(launchArgument)
    app.launch()
    return app
  }

}
