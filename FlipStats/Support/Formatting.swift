import Foundation

enum Formatting {
	static func games(_ count: Int) -> String {
		count == 1 ? "1 Spiel" : "\(count) Spiele"
	}

	static func rounds(_ count: Int) -> String {
		count == 1 ? "1 Runde" : "\(count) Runden"
	}

	/// Use `dative` after prepositions such as "mit" ("mit 210 Punkten").
	static func points(_ count: Int, dative: Bool = false) -> String {
		count == 1 ? "1 Punkt" : "\(count) \(dative ? "Punkten" : "Punkte")"
	}

	static func skulls(_ count: Int) -> String {
		count == 1 ? "1 Totenkopf" : "\(count) Totenköpfe"
	}

	/// Skulls as emoji: one per skull, or a count once there are too many to tell apart.
	static func skullIcons(_ count: Int) -> String {
		count > 3 ? "💀 × \(count)" : String(repeating: "💀", count: max(0, count))
	}

	static func average(_ value: Double?) -> String {
		guard let value else {
			return "–"
		}

		return value.formatted(.number.precision(.fractionLength(1)))
	}

	static func percent(_ value: Double?) -> String {
		guard let value else {
			return "–"
		}

		return value.formatted(.percent.precision(.fractionLength(0)))
	}

	static func names(_ names: [String]) -> String {
		names.formatted(.list(type: .and))
	}
}
