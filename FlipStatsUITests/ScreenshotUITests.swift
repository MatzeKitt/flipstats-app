import XCTest

/// Takes the App Store screenshots with the sample data.
///
/// Skipped unless the directory to write to is set:
///
/// ```sh
/// TEST_RUNNER_SCREENSHOT_DIR="$PWD/AppStore/screenshots/iphone" xcodebuild test …
/// ```
final class ScreenshotUITests: XCTestCase {
	private var directory: URL!

	override func setUpWithError() throws {
		continueAfterFailure = false

		guard let path = ProcessInfo.processInfo.environment["SCREENSHOT_DIR"], !path.isEmpty else {
			throw XCTSkip("Set TEST_RUNNER_SCREENSHOT_DIR to take App Store screenshots.")
		}

		directory = URL(fileURLWithPath: path, isDirectory: true)
		try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
	}

	@MainActor
	func testAppStoreScreenshots() throws {
		XCUIDevice.shared.orientation = .portrait

		let app = XCUIApplication()
		app.launchArguments = ["--uitesting", "--sample-data"]
		app.launch()

		// Running game with its rounds table.
		let runningGame = app.collectionViews.firstMatch.buttons.firstMatch
		XCTAssertTrue(runningGame.waitForExistence(timeout: 5))
		save(app, name: "2-Spiele")
		runningGame.tap()
		XCTAssertTrue(app.buttons["addRoundButton"].waitForExistence(timeout: 3))
		save(app, name: "1-Spielstand")

		// Entering a round.
		app.buttons["addRoundButton"].tap()
		let firstField = app.textFields["scoreField-0"]
		XCTAssertTrue(firstField.waitForExistence(timeout: 3))
		firstField.tap()
		firstField.typeText("42")
		let secondField = app.textFields["scoreField-1"]
		secondField.tap()
		secondField.typeText("17")
		save(app, name: "3-Runde")
		app.buttons["saveRoundButton"].tap()

		// Statistics and players.
		tab("Statistik", in: app).tap()
		XCTAssertTrue(app.descendants(matching: .any)["statistics-Anna"].waitForExistence(timeout: 3))
		save(app, name: "4-Statistik")

		tab("Spieler", in: app).tap()
		XCTAssertTrue(app.staticTexts["Ben"].waitForExistence(timeout: 3))
		save(app, name: "5-Spieler")

	}

	/// Expects the simulator in dark mode: `take-screenshots.sh` switches it with `simctl ui`,
	/// because `XCUIDevice.appearance` does not reliably reach the app before the screenshot.
	@MainActor
	func testAppStoreScreenshotDarkMode() throws {
		XCUIDevice.shared.orientation = .portrait

		let app = XCUIApplication()
		app.launchArguments = ["--uitesting", "--sample-data"]
		app.launch()

		tab("Statistik", in: app).tap()
		XCTAssertTrue(app.descendants(matching: .any)["statistics-Anna"].waitForExistence(timeout: 3))
		save(app, name: "6-Statistik-Dunkel")
	}

	/// The tab bar is a `UITabBar` on iPhone and a segmented bar at the top on iPad.
	@MainActor
	private func tab(_ name: String, in app: XCUIApplication) -> XCUIElement {
		let tabBarButton = app.tabBars.buttons[name]
		return tabBarButton.exists ? tabBarButton : app.buttons[name].firstMatch
	}

	@MainActor
	private func save(_ app: XCUIApplication, name: String) {
		RunLoop.current.run(until: Date().addingTimeInterval(0.5))
		let screenshot = XCUIScreen.main.screenshot()
		let url = directory.appendingPathComponent("\(name).png")

		do {
			try screenshot.pngRepresentation.write(to: url)
		} catch {
			XCTFail("Could not write \(url.path): \(error)")
		}
	}
}
