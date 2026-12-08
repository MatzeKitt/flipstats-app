import Foundation
import SwiftData

/// Aggregated results of a player over all finished games.
struct PlayerStatistics: Identifiable, Equatable {
	let id: PersistentIdentifier
	let name: String
	let avatar: AvatarStyle
	let gamesPlayed: Int
	let wins: Int
	let totalPoints: Int
	let bestGame: Int?
	/// Skulls received over all finished games.
	let skulls: Int

	init(player: Player) {
		let finished = player.participations.filter { $0.game?.isFinished == true }

		id = player.persistentModelID
		name = player.name
		avatar = player.avatar
		gamesPlayed = finished.count
		wins = finished.filter(\.isWinner).count
		totalPoints = finished.reduce(0) { $0 + $1.total }
		bestGame = finished.map(\.total).max()
		skulls = finished.reduce(0) { $0 + $1.receivedSkullCount }
	}

	/// Average points per game, `nil` without any finished game.
	var averagePoints: Double? {
		gamesPlayed > 0 ? Double(totalPoints) / Double(gamesPlayed) : nil
	}

	/// Share of games won (0…1), `nil` without any finished game.
	var winRate: Double? {
		gamesPlayed > 0 ? Double(wins) / Double(gamesPlayed) : nil
	}
}

enum StatisticsSortOrder: String, CaseIterable, Identifiable {
	case wins
	case points
	case average
	case games
	case skulls

	var id: Self { self }

	var title: String {
		switch self {
		case .wins: "Siege"
		case .points: "Punkte"
		case .average: "Ø Punkte"
		case .games: "Spiele"
		case .skulls: "💀"
		}
	}

	/// Spoken title for VoiceOver, where `title` is an emoji.
	var accessibilityTitle: String {
		self == .skulls ? "Totenköpfe" : title
	}
}

extension Array where Element == PlayerStatistics {
	/// Sorts by the chosen metric (highest first); ties fall back to wins, average and name.
	func ranked(by order: StatisticsSortOrder) -> [PlayerStatistics] {
		sorted { lhs, rhs in
			let primary: (PlayerStatistics) -> Double = switch order {
			case .wins: { Double($0.wins) }
			case .points: { Double($0.totalPoints) }
			case .average: { $0.averagePoints ?? -1 }
			case .games: { Double($0.gamesPlayed) }
			case .skulls: { Double($0.skulls) }
			}

			let lhsKeys = [primary(lhs), Double(lhs.wins), lhs.averagePoints ?? -1]
			let rhsKeys = [primary(rhs), Double(rhs.wins), rhs.averagePoints ?? -1]

			for (left, right) in zip(lhsKeys, rhsKeys) where left != right {
				return left > right
			}

			return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
		}
	}
}
