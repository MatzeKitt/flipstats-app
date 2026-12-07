import XCTest

/// The app has no own appearance setting: it always follows the device's light or dark mode.
final class AppearanceUITests: XCTestCase {
	override func setUpWithError() throws {
		continueAfterFailure = false
	}

	override func tearDown() async throws {
		await MainActor.run {
			XCUIDevice.shared.appearance = .light
		}
		try await super.tearDown()
	}

	@MainActor
	func testFollowsDeviceAppearance() throws {
		XCUIDevice.shared.appearance = .dark

		let app = XCUIApplication()
		app.launchArguments = ["--uitesting", "--sample-data"]
		app.launch()
		assertAppearance(.dark, of: app, "launch, device dark")

		app.tabBars.buttons["Statistik"].tap()
		assertAppearance(.dark, of: app, "statistics, device dark")

		XCUIDevice.shared.appearance = .light
		assertAppearance(.light, of: app, "device switched to light")

		XCUIDevice.shared.appearance = .dark
		assertAppearance(.dark, of: app, "device switched to dark")

		app.terminate()
		XCUIDevice.shared.appearance = .light
		app.launch()
		assertAppearance(.light, of: app, "launch, device light")
	}

	/// Compares the average brightness of the screen; light screens are mostly white, dark ones black.
	@MainActor
	private func assertAppearance(_ expected: XCUIDevice.Appearance, of app: XCUIApplication, _ context: String, file: StaticString = #filePath, line: UInt = #line) {
		var brightness = 0.0
		let deadline = Date().addingTimeInterval(3)

		repeat {
			brightness = averageBrightness(app.screenshot().image)
			if (expected == .dark) == (brightness < 0.5) {
				break
			}
			RunLoop.current.run(until: Date().addingTimeInterval(0.25))
		} while Date() < deadline

		let attachment = XCTAttachment(screenshot: app.screenshot())
		attachment.name = context
		attachment.lifetime = .keepAlways
		add(attachment)

		XCTAssertEqual(brightness < 0.5, expected == .dark, "\(context): brightness \(brightness)", file: file, line: line)
	}

	private func averageBrightness(_ image: UIImage) -> Double {
		let width = 20, height = 40
		var pixels = [UInt8](repeating: 0, count: width * height * 4)
		let context = CGContext(
			data: &pixels, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
			space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
		)!
		context.draw(image.cgImage!, in: CGRect(x: 0, y: 0, width: width, height: height))

		var total = 0.0
		for index in stride(from: 0, to: pixels.count, by: 4) {
			total += 0.2126 * Double(pixels[index]) + 0.7152 * Double(pixels[index + 1]) + 0.0722 * Double(pixels[index + 2])
		}

		return total / Double(width * height) / 255
	}
}
