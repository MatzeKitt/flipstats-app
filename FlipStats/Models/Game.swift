import Foundation
import SwiftData

/// One game of Flip 7, played over several rounds until someone reaches the target score.
@Model
final class Game {
	static let defaultTargetScore = 200

	var createdAt: Date
	var finishedAt: Date?
	var targetScore: Int
	var roundCount: Int

	@Relationship(deleteRule: .cascade, inverse: \GameParticipant.game)
	var participants: [GameParticipant] = []

	init(createdAt: Date = .now, targetScore: Int = Game.defaultTargetScore) {
		self.createdAt = createdAt
		self.targetScore = targetScore
		self.roundCount = 0
	}

	/// Creates a game with the given players, seated in the given order.
	@discardableResult
	static func create(
		players: [Player],
		targetScore: Int = Game.defaultTargetScore,
		createdAt: Date = .now,
		in context: ModelContext
	) -> Game {
		let game = Game(createdAt: createdAt, targetScore: targetScore)
		context.insert(game)

		for (index, player) in players.enumerated() {
			let participant = GameParticipant(order: index, name: player.name)
			context.insert(participant)
			participant.player = player
			participant.game = game
		}

		return game
	}

	var isFinished: Bool {
		finishedAt != nil
	}

	/// Participants in play order.
	var orderedParticipants: [GameParticipant] {
		participants.sorted { $0.order < $1.order }
	}

	/// Participants by total points (highest first), ties keep the play order.
	var standings: [GameParticipant] {
		participants.sorted { lhs, rhs in
			lhs.total != rhs.total ? lhs.total > rhs.total : lhs.order < rhs.order
		}
	}

	var highestTotal: Int? {
		participants.map(\.total).max()
	}

	/// Everyone sharing the highest total, once at least one round was played.
	var leaders: [GameParticipant] {
		guard roundCount > 0, let highestTotal else {
			return []
		}

		return orderedParticipants.filter { $0.total == highestTotal }
	}

	var winners: [GameParticipant] {
		isFinished ? leaders : []
	}

	var hasReachedTarget: Bool {
		participants.contains { $0.total >= targetScore }
	}

	/// Points of a round in play order.
	func points(inRound round: Int) -> [Int] {
		orderedParticipants.map { $0.score(inRound: round) ?? 0 }
	}

	/// Appends a round. `points` must be in play order.
	func addRound(_ points: [Int]) {
		updateRound(roundCount, points: points)
		roundCount += 1
	}

	/// Replaces the points of an existing round. `points` must be in play order.
	func updateRound(_ round: Int, points: [Int]) {
		for (participant, value) in zip(orderedParticipants, points) {
			participant.setScore(value, inRound: round)
		}
	}

	func removeRound(_ round: Int) {
		guard round >= 0, round < roundCount else {
			return
		}

		for participant in participants where participant.scores.indices.contains(round) {
			participant.scores.remove(at: round)
		}

		roundCount -= 1
	}

	func finish(at date: Date = .now) {
		finishedAt = date
	}

	func reopen() {
		finishedAt = nil
	}
}
