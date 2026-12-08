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
	/// Skulls received per round (something bad happened); index 0 is round 1.
	/// Skulls stay with the participant over the following rounds until they get removed.
	var receivedSkulls: [Int] = []
	/// Skulls removed per round; index 0 is round 1.
	var removedSkulls: [Int] = []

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

	/// Skulls the participant has now, after the last round.
	var skullCount: Int {
		skullCount(afterRound: max(receivedSkulls.count, removedSkulls.count) - 1)
	}

	/// Skulls received over all rounds; removing them doesn't lower this number.
	var receivedSkullCount: Int {
		receivedSkulls.reduce(0, +)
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

	func receivedSkulls(inRound round: Int) -> Int {
		receivedSkulls.indices.contains(round) ? receivedSkulls[round] : 0
	}

	func removedSkulls(inRound round: Int) -> Int {
		removedSkulls.indices.contains(round) ? removedSkulls[round] : 0
	}

	/// Skulls the participant has at the end of a round; `-1` gives the start of the game.
	func skullCount(afterRound round: Int) -> Int {
		guard round >= 0 else {
			return 0
		}

		return (0...round).reduce(0) { count, index in
			max(0, count + receivedSkulls(inRound: index) - removedSkulls(inRound: index))
		}
	}

	/// Sets how many skulls the participant has at the end of a round. Compared with the
	/// previous round, more skulls count as received and fewer as removed in this round.
	func setSkullCount(_ count: Int, afterRound round: Int) {
		guard round >= 0 else {
			return
		}

		let previous = skullCount(afterRound: round - 1)
		let count = max(0, count)

		while receivedSkulls.count <= round {
			receivedSkulls.append(0)
		}

		while removedSkulls.count <= round {
			removedSkulls.append(0)
		}

		receivedSkulls[round] = max(0, count - previous)
		removedSkulls[round] = max(0, previous - count)
	}

	/// Whether this participant won the (finished) game. Ties produce several winners.
	var isWinner: Bool {
		guard let game, game.isFinished, game.roundCount > 0 else {
			return false
		}

		return total == game.highestTotal
	}
}
