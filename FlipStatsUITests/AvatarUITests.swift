import XCTest

final class AvatarUITests: XCTestCase {
	override func setUpWithError() throws {
		continueAfterFailure = false
	}

	/// Picks an emoji and a background color for a player and checks they are kept.
	@MainActor
	func testChooseEmojiAvatar() throws {
		let app = XCUIApplication()
		app.launchArguments = ["--uitesting", "--sample-data"]
		app.launch()

		app.tabBars.buttons["Spieler"].tap()
		app.staticTexts["Anna"].tap()

		app.buttons["avatarButton"].tap()
		XCTAssertTrue(app.buttons["photoPickerButton"].waitForExistence(timeout: 3))
		attachScreenshot(app, name: "1-Avatar-Auswahl")

		app.buttons["avatarColor-yellow"].tap()

		let panda = app.buttons["emoji-🐼"]
		app.swipeUp()
		XCTAssertTrue(panda.waitForExistence(timeout: 3))
		panda.tap()
		XCTAssertTrue(panda.isSelected)
		app.swipeDown()
		attachScreenshot(app, name: "2-Panda-Gelb")

		app.navigationBars.buttons.element(boundBy: 0).tap()
		attachScreenshot(app, name: "3-Spieler-Formular")
		app.buttons["savePlayerButton"].tap()
		attachScreenshot(app, name: "4-Spielerliste")

		// Reopen: the choice was saved.
		app.staticTexts["Anna"].tap()
		app.buttons["avatarButton"].tap()
		XCTAssertTrue(app.buttons["avatarColor-yellow"].waitForExistence(timeout: 3))
		XCTAssertTrue(app.buttons["avatarColor-yellow"].isSelected)
		app.swipeUp()
		XCTAssertTrue(app.buttons["emoji-🐼"].isSelected)

		// The emoji keyboard field for Memoji and Genmoji is available.
		app.swipeDown()
		XCTAssertTrue(app.textViews["emojiInputField"].exists)
	}

	@MainActor
	private func attachScreenshot(_ app: XCUIApplication, name: String) {
		let attachment = XCTAttachment(screenshot: app.screenshot())
		attachment.name = name
		attachment.lifetime = .keepAlways
		add(attachment)
	}
}
