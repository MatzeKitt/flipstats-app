import Foundation
import SwiftData

/// A person who can take part in games.
@Model
final class Player {
	var name: String
	var createdAt: Date

	/// Photo, Memoji, Genmoji or generated image; shown instead of emoji or initials.
	@Attribute(.externalStorage) var avatarImageData: Data?
	/// Emoji shown instead of the initials.
	var avatarEmoji: String?
	/// Raw value of `AvatarColor`; `nil` picks a color from the name.
	var avatarColor: String?

	/// Deleting a player keeps past games intact: the participant falls back to its stored name.
	@Relationship(deleteRule: .nullify, inverse: \GameParticipant.player)
	var participations: [GameParticipant] = []

	init(name: String, createdAt: Date = .now) {
		self.name = name
		self.createdAt = createdAt
	}

	static func normalizedName(_ name: String) -> String {
		name.trimmingCharacters(in: .whitespacesAndNewlines)
	}

	var avatar: AvatarStyle {
		get {
			AvatarStyle(
				imageData: avatarImageData,
				emoji: avatarEmoji,
				color: avatarColor.flatMap(AvatarColor.init(rawValue:))
			)
		}
		set {
			avatarImageData = newValue.imageData
			avatarEmoji = newValue.emoji
			avatarColor = newValue.color?.rawValue
		}
	}

	/// Whether `name` matches this player's name, ignoring case and diacritics.
	func hasName(_ name: String) -> Bool {
		self.name.compare(
			Player.normalizedName(name),
			options: [.caseInsensitive, .diacriticInsensitive]
		) == .orderedSame
	}
}
