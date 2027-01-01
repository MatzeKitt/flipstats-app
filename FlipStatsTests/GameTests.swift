import SwiftData
import Testing
@testable import FlipStats

@MainActor
struct GameTests {
	let container: ModelContainer
	let context: ModelContext

	init() throws {
		container = try ModelContainer(
			for: Player.self, Game.self, GameParticipant.self,
			configurations: ModelConfiguration(isStoredInMemoryOnly: true)
		)
		context = container.mainContext
	}

	private func makePlayers(_ names: String...) -> [Player] {
		names.map { name in
			let player = Player(name: name)
			context.insert(player)
			return player
		}
	}

	@Test func keepsPlayOrder() {
		let players = makePlayers("Clara", "Anna", "Ben")
		let game = Game.create(players: players, in: context)

		#expect(game.orderedParticipants.map(\.displayName) == ["Clara", "Anna", "Ben"])
		#expect(game.targetScore == 200)
		#expect(game.roundCount == 0)
		#expect(game.leaders.isEmpty)
	}

	@Test func startingPlayerRotatesEveryRound() {
		let game = Game.create(players: makePlayers("Clara", "Anna", "Ben"), in: context)
		#expect(game.nextStartingParticipant?.displayName == "Clara")

		game.addRound([10, 20, 30])
		#expect(game.nextStartingParticipant?.displayName == "Anna")

		game.addRound([10, 20, 30])
		game.addRound([10, 20, 30])
		#expect(game.nextStartingParticipant?.displayName == "Clara")
		#expect(game.startingParticipant(inRound: 2)?.displayName == "Ben")

		game.finish()
		#expect(game.nextStartingParticipant == nil)
		#expect(Game().nextStartingParticipant == nil)
	}

	@Test func sumsRoundsPerPlayer() {
		let game = Game.create(players: makePlayers("Anna", "Ben"), in: context)

		game.addRound([25, 0])
		game.addRound([40, 33])
		game.addRound([0, 51])

		#expect(game.roundCount == 3)
		#expect(game.orderedParticipants.map(\.total) == [65, 84])
		#expect(game.points(inRound: 1) == [40, 33])
		#expect(game.standings.map(\.displayName) == ["Ben", "Anna"])
		#expect(game.leaders.map(\.displayName) == ["Ben"])
	}

	@Test func editsAndRemovesRounds() {
		let game = Game.create(players: makePlayers("Anna", "Ben"), in: context)
		game.addRound([10, 20])
		game.addRound([30, 40])
		game.addRound([50, 60])

		game.updateRound(1, points: [0, 45])
		#expect(game.orderedParticipants.map(\.total) == [60, 125])

		game.removeRound(0)
		#expect(game.roundCount == 2)
		#expect(game.points(inRound: 0) == [0, 45])
		#expect(game.orderedParticipants.map(\.total) == [50, 105])

		game.removeRound(5)
		#expect(game.roundCount == 2)
	}

	@Test func carriesSkullsOverRounds() {
		let game = Game.create(players: makePlayers("Anna", "Ben"), in: context)
		game.addRound([10, 20], skulls: [2, 0])
		game.addRound([30, 40])
		game.addRound([50, 60], skulls: [3, 1])

		#expect(game.skullCounts(afterRound: 0) == [2, 0])
		#expect(game.skullCounts(afterRound: 1) == [2, 0])
		#expect(game.skullCounts(afterRound: 2) == [3, 1])
		#expect(game.orderedParticipants.map(\.receivedSkulls) == [[2, 0, 1], [0, 0, 1]])
		#expect(game.orderedParticipants.map(\.skullCount) == [3, 1])
		#expect(game.hasSkulls)

		// Skulls don't change the points.
		#expect(game.orderedParticipants.map(\.total) == [90, 120])
	}

	@Test func removesSkullsFromEarlierRounds() {
		let game = Game.create(players: makePlayers("Anna", "Ben"), in: context)
		game.addRound([10, 20], skulls: [2, 1])
		game.addRound([30, 40], skulls: [1, 0])

		let anna = game.orderedParticipants[0]
		#expect(anna.receivedSkulls(inRound: 1) == 0)
		#expect(anna.removedSkulls(inRound: 1) == 1)
		#expect(game.orderedParticipants.map(\.skullCount) == [1, 0])

		// Removing doesn't lower the number of received skulls.
		#expect(game.orderedParticipants.map(\.receivedSkullCount) == [2, 1])
		#expect(game.hasSkulls)
	}

	@Test func editsSkullsOfEarlierRounds() {
		let game = Game.create(players: makePlayers("Anna", "Ben"), in: context)
		game.addRound([10, 20], skulls: [2, 0])
		game.addRound([30, 40], skulls: [1, 0])

		// Editing only the points keeps the skulls.
		game.updateRound(0, points: [15, 20])
		#expect(game.skullCounts(afterRound: 0) == [2, 0])

		// Anna only got one skull in round 1; removing one in round 2 still applies.
		game.updateRound(0, points: [15, 20], skulls: [1, 0])
		#expect(game.skullCounts(afterRound: 0) == [1, 0])
		#expect(game.skullCounts(afterRound: 1) == [0, 0])
		#expect(game.orderedParticipants[0].receivedSkullCount == 1)

		game.removeRound(0)
		#expect(game.orderedParticipants[0].removedSkulls(inRound: 0) == 1)
		#expect(game.skullCounts(afterRound: 0) == [0, 0])
		#expect(!game.hasSkulls)
	}

	@Test func neverGoesBelowZeroSkulls() {
		let game = Game.create(players: makePlayers("Anna"), in: context)
		game.addRound([10], skulls: [-2])
		#expect(game.skullCounts(afterRound: 0) == [0])

		game.addRound([10], skulls: [1])
		game.updateRound(0, points: [10], skulls: [3])
		game.updateRound(1, points: [10], skulls: [0])
		game.updateRound(0, points: [10], skulls: [0])
		#expect(game.skullCounts(afterRound: 1) == [0])
	}

	@Test func detectsTargetScore() {
		let game = Game.create(players: makePlayers("Anna", "Ben"), targetScore: 100, in: context)
		game.addRound([60, 30])
		#expect(!game.hasReachedTarget)

		game.addRound([40, 10])
		#expect(game.hasReachedTarget)
	}

	@Test func winnersOnlyOnceFinished() {
		let game = Game.create(players: makePlayers("Anna", "Ben", "Clara"), in: context)
		game.addRound([120, 90, 205])

		#expect(game.winners.isEmpty)
		#expect(game.orderedParticipants.allSatisfy { !$0.isWinner })

		game.finish()
		#expect(game.winners.map(\.displayName) == ["Clara"])

		game.reopen()
		#expect(game.winners.isEmpty)
	}

	@Test func tieCountsForAllLeaders() {
		let game = Game.create(players: makePlayers("Anna", "Ben", "Clara"), in: context)
		game.addRound([210, 210, 150])
		game.finish()

		#expect(game.winners.map(\.displayName) == ["Anna", "Ben"])
	}

	@Test func deletedPlayerKeepsNameInGame() throws {
		let players = makePlayers("Anna", "Ben")
		let game = Game.create(players: players, in: context)
		game.addRound([10, 20])
		try context.save()

		context.delete(players[0])
		try context.save()

		#expect(game.orderedParticipants.map(\.displayName) == ["Anna", "Ben"])
		#expect(game.orderedParticipants.first?.player == nil)
	}
}
