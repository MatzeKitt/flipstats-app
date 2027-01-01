import XCTest

final class ScoreboardUITests: XCTestCase {
	override func setUpWithError() throws {
		continueAfterFailure = false
	}

	override func tearDown() async throws {
		await MainActor.run {
			XCUIDevice.shared.orientation = .portrait
		}
		try await super.tearDown()
	}

	/// Turns the iPhone in a running game: big totals in landscape, the details in portrait.
	@MainActor
	func testLandscapeShowsScoreboard() throws {
		try XCTSkipIf(UIDevice.current.userInterfaceIdiom == .pad, "The iPad keeps the details in landscape.")
		XCUIDevice.shared.orientation = .portrait

		let app = XCUIApplication()
		app.launchArguments = ["--uitesting", "--sample-data"]
		app.launch()

		app.collectionViews.firstMatch.buttons.firstMatch.tap()
		XCTAssertTrue(app.staticTexts["total-Clara"].waitForExistence(timeout: 3))
		XCTAssertEqual(app.staticTexts.matching(identifier: "startingPlayerBadge").count, 1)
		attachScreenshot(name: "1-Hochformat")

		XCUIDevice.shared.orientation = .landscapeLeft
		let total = app.staticTexts["scoreboardTotal-Clara"]
		XCTAssertTrue(total.waitForExistence(timeout: 5))
		XCTAssertEqual(total.label, "53")
		XCTAssertFalse(app.staticTexts["total-Clara"].exists)
		attachScreenshot(name: "2-Querformat")

		// A round can be entered in landscape; rotating keeps the sheet and what was typed.
		app.buttons["addRoundButton"].tap()
		let field = app.textFields["scoreField-0"]
		XCTAssertTrue(field.waitForExistence(timeout: 3))
		field.tap()
		field.typeText("42")
		attachScreenshot(name: "3-Runde-Querformat")
		XCUIDevice.shared.orientation = .portrait
		XCTAssertTrue(field.waitForExistence(timeout: 3))
		XCTAssertEqual(field.value as? String, "42")
		attachScreenshot(name: "4-Runde-Hochformat")
		XCUIDevice.shared.orientation = .landscapeLeft
		app.buttons["saveRoundButton"].tap()

		XCTAssertTrue(total.waitForExistence(timeout: 5))
		XCTAssertEqual(total.label, "95")
		attachScreenshot(name: "5-Querformat-nach-Runde")

		XCUIDevice.shared.orientation = .portrait
		XCTAssertTrue(app.staticTexts["total-Clara"].waitForExistence(timeout: 5))
		XCTAssertFalse(total.exists)
	}

	@MainActor
	private func attachScreenshot(name: String) {
		// Let the rotation finish. A screenshot of the app would be cropped in landscape.
		RunLoop.current.run(until: Date().addingTimeInterval(1))
		let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
		attachment.name = name
		attachment.lifetime = .keepAlways
		add(attachment)
	}
}
