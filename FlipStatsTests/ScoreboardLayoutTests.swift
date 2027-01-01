import CoreGraphics
import Testing
@testable import FlipStats

struct ScoreboardLayoutTests {
	/// Roughly the space on an iPhone in landscape.
	private let size = CGSize(width: 720, height: 300)

	@Test(arguments: 1...12)
	func fitsEveryone(count: Int) {
		let layout = ScoreboardLayout(count: count, digits: 3, size: size)

		#expect(layout.columns * layout.rows >= count)
		#expect(layout.columns * (layout.rows - 1) < count)
		#expect(layout.fontSize > 20)
	}

	@Test func usesOneRowForFewPlayers() {
		#expect(ScoreboardLayout(count: 2, digits: 3, size: size).rows == 1)
		#expect(ScoreboardLayout(count: 3, digits: 3, size: size).rows == 1)
		#expect(ScoreboardLayout(count: 8, digits: 3, size: size).rows > 1)
	}

	@Test func survivesAnEmptySize() {
		let layout = ScoreboardLayout(count: 0, digits: 1, size: .zero)

		#expect(layout.columns == 1)
		#expect(layout.rows == 1)
		#expect(layout.fontSize > 0)
	}
}
