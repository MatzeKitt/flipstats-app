import XCTest

final class ReorderUITests: XCTestCase {
	override func setUpWithError() throws {
		continueAfterFailure = false
	}

	/// Selects players for a new game, reorders them by drag and drop and removes one.
	@MainActor
	func testReorderPlayersByDragAndDrop() throws {
		let app = XCUIApplication()
		app.launchArguments = ["--uitesting", "--sample-data"]
		app.launch()

		app.buttons["newGameButton"].tap()

		for name in ["Anna", "Ben", "Clara"] {
			app.buttons["availablePlayer-\(name)"].tap()
		}

		XCTAssertEqual(selectedOrder(app), ["Anna", "Ben", "Clara"])

		// Drag Clara to the top.
		let clara = app.staticTexts["selectedPlayer-Clara"]
		let anna = app.staticTexts["selectedPlayer-Anna"]
		clara.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).press(
			forDuration: 1.2,
			thenDragTo: anna.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: -0.4)),
			withVelocity: .slow,
			thenHoldForDuration: 0.5
		)

		let reordered = NSPredicate { _, _ in self.selectedOrder(app) == ["Clara", "Anna", "Ben"] }
		wait(for: [XCTNSPredicateExpectation(predicate: reordered, object: nil)], timeout: 5)

		let screenshot = XCTAttachment(screenshot: app.screenshot())
		screenshot.name = "Reihenfolge"
		screenshot.lifetime = .keepAlways
		add(screenshot)

		app.buttons["removePlayer-Anna"].tap()
		XCTAssertTrue(app.buttons["availablePlayer-Anna"].waitForExistence(timeout: 3))
		XCTAssertEqual(selectedOrder(app), ["Clara", "Ben"])
	}

	/// Names of the selected players, top to bottom.
	@MainActor
	private func selectedOrder(_ app: XCUIApplication) -> [String] {
		app.staticTexts
			.matching(NSPredicate(format: "identifier BEGINSWITH 'selectedPlayer-'"))
			.allElementsBoundByIndex
			.sorted { $0.frame.minY < $1.frame.minY }
			.map(\.label)
	}
}
