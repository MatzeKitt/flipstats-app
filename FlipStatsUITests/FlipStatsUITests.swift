import XCTest

final class FlipStatsUITests: XCTestCase {
	override func setUpWithError() throws {
		continueAfterFailure = false
	}

	/// Creates players, starts a game, enters rounds, finishes the game and checks the statistics.
	@MainActor
	func testFullGameFlow() throws {
		let app = XCUIApplication()
		app.launchArguments = ["--uitesting"]
		app.launch()

		// Players
		app.tabBars.buttons["Spieler"].tap()

		for name in ["Anna", "Ben", "Clara"] {
			app.buttons["addPlayerButton"].tap()
			let field = app.textFields["playerNameField"]
			XCTAssertTrue(field.waitForExistence(timeout: 3))
			field.typeText(name)
			app.buttons["savePlayerButton"].tap()
			XCTAssertTrue(app.staticTexts[name].waitForExistence(timeout: 3))
		}

		attachScreenshot(app, name: "1-Spieler")

		// New game: pick Clara, Anna, Ben in this order.
		app.tabBars.buttons["Spiele"].tap()
		app.buttons["newGameButton"].tap()

		for name in ["Clara", "Anna", "Ben"] {
			let button = app.buttons["availablePlayer-\(name)"]
			XCTAssertTrue(button.waitForExistence(timeout: 3))
			button.tap()
		}

		XCTAssertTrue(app.descendants(matching: .any)["selectedPlayer-Ben"].exists)
		attachScreenshot(app, name: "2-Neues-Spiel")
		app.buttons["startGameButton"].tap()

		// Round 1: Ben gets two skulls.
		XCTAssertTrue(app.buttons["addRoundButton"].waitForExistence(timeout: 3))
		enterRound(app, points: ["120", "35", ""], skulls: [2: 2])
		XCTAssertEqual(app.staticTexts["total-Clara"].label, "120")
		XCTAssertEqual(app.staticTexts["total-Anna"].label, "35")
		XCTAssertEqual(app.staticTexts["total-Ben"].label, "0")

		// Round 2 reaches the target score and offers to finish. Anna gets a skull, Ben loses one from round 1.
		enterRound(app, points: ["90", "41", "77"], skulls: [1: 1], removedSkulls: [2: 1])
		XCTAssertEqual(app.staticTexts["total-Clara"].label, "210")

		let finishButton = app.alerts.buttons["Spiel beenden"]
		XCTAssertTrue(finishButton.waitForExistence(timeout: 3))
		attachScreenshot(app, name: "3-Ziel-erreicht")
		finishButton.tap()

		let banner = app.descendants(matching: .any)["winnerBanner"]
		XCTAssertTrue(banner.waitForExistence(timeout: 3))
		XCTAssertTrue(banner.label.contains("Clara"))
		XCTAssertEqual(app.staticTexts["skullTotal-Ben"].label, "1")
		XCTAssertEqual(app.staticTexts["skullTotal-Anna"].label, "1")
		XCTAssertEqual(app.staticTexts["skullTotal-Clara"].label, "0")
		XCTAssertTrue(app.descendants(matching: .any)["roundCell-0-2"].label.contains("2 Totenköpfe erhalten"))
		XCTAssertTrue(app.descendants(matching: .any)["roundCell-1-2"].label.contains("1 Totenkopf entfernt"))

		// Correct round 1: Ben only got one skull, so the one removed in round 2 was his last.
		app.descendants(matching: .any)["roundCell-0-2"].tap()
		let benSkulls = app.steppers["skullStepper-2"]
		XCTAssertTrue(benSkulls.waitForExistence(timeout: 3))
		benSkulls.buttons.element(boundBy: 0).tap()
		app.buttons["saveRoundButton"].tap()
		XCTAssertEqual(app.staticTexts["skullTotal-Ben"].label, "0")
		XCTAssertEqual(app.staticTexts["total-Ben"].label, "77")
		attachScreenshot(app, name: "4-Spiel-beendet")

		// Statistics
		app.tabBars.buttons["Statistik"].tap()
		for name in ["Anna", "Ben", "Clara"] {
			XCTAssertTrue(app.descendants(matching: .any)["statistics-\(name)"].waitForExistence(timeout: 3))
		}
		attachScreenshot(app, name: "5-Statistik")
	}

	@MainActor
	/// `skulls` and `removedSkulls` map a player's index in play order to the number of taps on + and –.
	private func enterRound(
		_ app: XCUIApplication,
		points: [String],
		skulls: [Int: Int] = [:],
		removedSkulls: [Int: Int] = [:]
	) {
		app.buttons["addRoundButton"].tap()

		for (index, value) in points.enumerated() where !value.isEmpty {
			let field = app.textFields["scoreField-\(index)"]
			XCTAssertTrue(field.waitForExistence(timeout: 3))
			field.tap()
			field.typeText(value)
		}

		for (index, taps) in skulls {
			let increment = app.steppers["skullStepper-\(index)"].buttons.element(boundBy: 1)
			(0..<taps).forEach { _ in increment.tap() }
		}

		for (index, taps) in removedSkulls {
			let decrement = app.steppers["skullStepper-\(index)"].buttons.element(boundBy: 0)

			for _ in 0..<taps {
				XCTAssertTrue(decrement.isEnabled, "No skull left to remove")
				decrement.tap()
			}
		}

		app.buttons["saveRoundButton"].tap()
		XCTAssertTrue(app.buttons["addRoundButton"].waitForExistence(timeout: 3) || app.alerts.firstMatch.waitForExistence(timeout: 3))
	}

	@MainActor
	private func attachScreenshot(_ app: XCUIApplication, name: String) {
		let attachment = XCTAttachment(screenshot: app.screenshot())
		attachment.name = name
		attachment.lifetime = .keepAlways
		add(attachment)
	}
}
