import SwiftUI

/// Marks the player who begins the round.
struct StartingPlayerBadge: View {
	var body: some View {
		Text("Beginnt")
			.font(.caption2.weight(.semibold))
			.foregroundStyle(Color.flipOnAccent)
			.padding(.horizontal, 7)
			.padding(.vertical, 2)
			.background(Color.accentColor, in: Capsule())
			.fixedSize()
			.accessibilityIdentifier("startingPlayerBadge")
	}
}

extension View {
	/// Tints the list row of the player who begins the round; all others keep the default background.
	func startingPlayerRowBackground(_ isStarting: Bool) -> some View {
		listRowBackground(
			isStarting
				? Color(uiColor: .secondarySystemGroupedBackground).overlay(Color.accentColor.opacity(0.14))
				: nil
		)
	}
}

#Preview {
	StartingPlayerBadge()
}
