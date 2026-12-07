import SwiftUI

/// A player's avatar: their image, emoji or initials on a colored circle.
struct PlayerAvatar: View {
	let name: String
	var style = AvatarStyle()
	var size: CGFloat = 36

	init(name: String, style: AvatarStyle = AvatarStyle(), size: CGFloat = 36) {
		self.name = name
		self.style = style
		self.size = size
	}

	init(player: Player, size: CGFloat = 36) {
		self.init(name: player.name, style: player.avatar, size: size)
	}

	init(participant: GameParticipant, size: CGFloat = 36) {
		self.init(name: participant.displayName, style: participant.player?.avatar ?? AvatarStyle(), size: size)
	}

	private var background: AvatarColor {
		style.color ?? AvatarColor.defaultColor(for: name)
	}

	private var initials: String {
		let parts = name.split(separator: " ").prefix(2)
		let letters = parts.compactMap(\.first).map(String.init).joined()
		return letters.isEmpty ? "?" : letters.uppercased()
	}

	var body: some View {
		ZStack {
			Circle()
				.fill(background.color.gradient)

			if let data = style.imageData, let image = AvatarImageCache.image(for: data) {
				Image(uiImage: image)
					.resizable()
					.scaledToFill()
			} else if let emoji = style.emoji {
				Text(emoji)
					.font(.system(size: size * 0.58))
			} else {
				Text(initials)
					.font(.system(size: size * 0.4, weight: .semibold, design: .rounded))
					.foregroundStyle(background.prefersDarkText ? Color(hex: 0x0B2540) : Color.white)
			}
		}
		.frame(width: size, height: size)
		.clipShape(Circle())
		.accessibilityHidden(true)
	}
}

#Preview {
	HStack {
		PlayerAvatar(name: "Anna")
		PlayerAvatar(name: "Ben Müller", style: AvatarStyle(emoji: "🦊", color: .orange))
		PlayerAvatar(name: "Clara", style: AvatarStyle(color: .yellow), size: 52)
	}
}
