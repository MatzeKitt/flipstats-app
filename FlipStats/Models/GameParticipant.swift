import Foundation
import SwiftData

/// A player's seat in a single game, including the points of every round.
@Model
final class GameParticipant {
	/// Position in the play order, starting at 0.
	var order: Int
	/// Name at the time the game was created, used if the player gets deleted.
	var name: String
	/// Points per round; index 0 is round 1.
	var scores: [Int] = []

	var player: Player?
	var game: Game?

	init(order: Int, name: String) {
		self.order = order
		self.name = name
	}

	var displayName: String {
		player?.name ?? name
	}

	var total: Int {
		scores.reduce(0, +)
	}

	func score(inRound round: Int) -> Int? {
		scores.indices.contains(round) ? scores[round] : nil
	}

	func setScore(_ points: Int, inRound round: Int) {
		while scores.count <= round {
			scores.append(0)
		}

		scores[round] = points
	}

	/// Whether this participant won the (finished) game. Ties produce several winners.
	var isWinner: Bool {
		guard let game, game.isFinished, game.roundCount > 0 else {
			return false
		}

		return total == game.highestTotal
	}
}
