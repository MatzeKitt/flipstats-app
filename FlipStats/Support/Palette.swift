import SwiftUI
import UIKit

/// Colors taken from the Flip 7 box cover, with brighter variants for dark mode.
extension Color {
	static let flipYellow = Color(hex: 0xF2D21B)
	static let flipCoral = Color(light: 0xD64A42, dark: 0xFF7A70)
	static let flipNavy = Color(light: 0x113280, dark: 0x4A6FD6)

	/// Shades that keep white initials readable (avatars).
	static let flipTeal = Color(light: 0x007F93, dark: 0x0A93A8)
	static let flipOrange = Color(light: 0xD9622B, dark: 0xE0703A)
	static let flipGold = Color(light: 0xB08D00, dark: 0xB89A10)
	static let flipGreen = Color(light: 0x2F8F57, dark: 0x349E61)

	/// Light backgrounds for emoji avatars (dark initials on top).
	static let flipTurquoise = Color(light: 0x00CCDF, dark: 0x00B5C8)
	static let flipPink = Color(light: 0xEA7F80, dark: 0xE06F72)
	static let flipViolet = Color(light: 0x4B4DB0, dark: 0x6A6CD0)

	/// Text and icons on top of the accent color (bright turquoise in dark mode needs dark text).
	static let flipOnAccent = Color(light: 0xFFFFFF, dark: 0x0B2540)

	init(hex: UInt32) {
		self.init(uiColor: UIColor(hex: hex))
	}

	init(light: UInt32, dark: UInt32) {
		self.init(uiColor: UIColor { traits in
			UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
		})
	}
}

private extension UIColor {
	convenience init(hex: UInt32) {
		self.init(
			red: CGFloat((hex >> 16) & 0xFF) / 255,
			green: CGFloat((hex >> 8) & 0xFF) / 255,
			blue: CGFloat(hex & 0xFF) / 255,
			alpha: 1
		)
	}
}

extension View {
	/// Filled accent button whose label stays readable in light and dark mode.
	func prominentButtonStyle() -> some View {
		buttonStyle(.borderedProminent)
			.foregroundStyle(Color.flipOnAccent)
	}
}
