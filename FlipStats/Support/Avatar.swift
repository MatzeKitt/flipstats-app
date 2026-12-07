import SwiftUI

/// How a player's avatar looks. An image wins over an emoji, an emoji over the initials.
struct AvatarStyle: Equatable {
	var imageData: Data?
	var emoji: String?
	/// Background color; `nil` picks one from the name.
	var color: AvatarColor?

	var isCustom: Bool {
		imageData != nil || emoji != nil || color != nil
	}
}

enum AvatarColor: String, CaseIterable, Identifiable {
	case teal
	case coral
	case navy
	case green
	case orange
	case gold
	case turquoise
	case yellow
	case pink
	case violet

	/// Colors picked automatically from the name; white initials stay readable on all of them.
	static let namePalette: [AvatarColor] = [.teal, .coral, .navy, .green, .orange, .gold]

	var id: Self { self }

	var color: Color {
		switch self {
		case .teal: .flipTeal
		case .coral: .flipCoral
		case .navy: .flipNavy
		case .green: .flipGreen
		case .orange: .flipOrange
		case .gold: .flipGold
		case .turquoise: .flipTurquoise
		case .yellow: .flipYellow
		case .pink: .flipPink
		case .violet: .flipViolet
		}
	}

	var title: String {
		switch self {
		case .teal: "Petrol"
		case .coral: "Koralle"
		case .navy: "Marineblau"
		case .green: "Grün"
		case .orange: "Orange"
		case .gold: "Gold"
		case .turquoise: "Türkis"
		case .yellow: "Gelb"
		case .pink: "Rosa"
		case .violet: "Violett"
		}
	}

	/// Light backgrounds need dark initials.
	var prefersDarkText: Bool {
		[.turquoise, .yellow, .pink].contains(self)
	}

	/// A stable color for a name.
	static func defaultColor(for name: String) -> AvatarColor {
		let hash = name.lowercased().unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) & 0x7FFF_FFFF }
		return namePalette[hash % namePalette.count]
	}
}

/// Predefined emojis for the avatar picker.
enum EmojiCatalog {
	struct Group: Identifiable {
		let title: String
		let emojis: [String]

		var id: String { title }
	}

	static let groups: [Group] = [
		Group(title: "Gesichter", emojis: ["😀", "😎", "🤓", "🥳", "😇", "🤠", "🥸", "😈", "🤖", "👻", "👽", "🤡"]),
		Group(title: "Tiere", emojis: ["🐶", "🐱", "🦊", "🐻", "🐼", "🐨", "🐯", "🦁", "🐸", "🐵", "🦄", "🐙", "🦖", "🐧", "🦉", "🐝"]),
		Group(title: "Spiel & Glück", emojis: ["🃏", "🎲", "🎯", "🏆", "👑", "🍀", "🔥", "⚡️", "🌈", "🚀", "💎", "🎩"]),
		Group(title: "Essen", emojis: ["🍕", "🍔", "🌮", "🍩", "🍪", "🍉", "🍓", "🥑", "🧁", "🍿", "🥨", "☕️"]),
	]

	static var all: [String] {
		groups.flatMap(\.emojis)
	}
}

extension Character {
	/// Whether the character renders as an emoji (not digits or symbols like "#" or "©").
	var isEmoji: Bool {
		guard let first = unicodeScalars.first else {
			return false
		}

		return first.properties.isEmojiPresentation || (first.properties.isEmoji && unicodeScalars.count > 1)
	}
}
