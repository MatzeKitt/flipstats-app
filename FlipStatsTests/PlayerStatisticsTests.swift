import SwiftData
import Testing
@testable import FlipStats

@MainActor
struct PlayerStatisticsTests {
	let container: ModelContainer
	let context: ModelContext
	let anna = Player(name: "Anna")
	let ben = Player(name: "Ben")
	let clara = Player(name: "Clara")

	init() throws {
		container = try ModelContainer(
			for: Player.self, Game.self, GameParticipant.self,
			configurations: ModelConfiguration(isStoredInMemoryOnly: true)
		)
		context = container.mainContext
		[anna, ben, clara].forEach(context.insert)

		// Game 1: Anna 210, Ben 150 → Anna wins. Anna gets a skull and loses it again, Ben gets two.
		let first = Game.create(players: [anna, ben], in: context)
		first.addRound([110, 80], skulls: [1, 0])
		first.addRound([100, 70], skulls: [0, 2])
		first.finish()

		// Game 2: Ben 205, Clara 205, Anna 90 → Ben and Clara tie. Ben gets one skull, Anna three.
		let second = Game.create(players: [ben, clara, anna], in: context)
		second.addRound([205, 205, 90], skulls: [1, 0, 3])
		second.finish()

		// Game 3 is still running and must not count.
		let running = Game.create(players: [anna, clara], in: context)
		running.addRound([300, 0], skulls: [5, 1])
	}

	@Test func aggregatesFinishedGamesOnly() {
		let stats = PlayerStatistics(player: anna)

		#expect(stats.gamesPlayed == 2)
		#expect(stats.wins == 1)
		#expect(stats.totalPoints == 300)
		#expect(stats.averagePoints == 150)
		#expect(stats.winRate == 0.5)
		#expect(stats.bestGame == 210)
		// Received skulls count, even the one removed again.
		#expect(stats.skulls == 4)
	}

	@Test func tiesCountAsWinForEveryone() {
		#expect(PlayerStatistics(player: ben).wins == 1)
		#expect(PlayerStatistics(player: clara).wins == 1)
	}

	@Test func playerWithoutGamesHasNoAverage() {
		let david = Player(name: "David")
		context.insert(david)
		let stats = PlayerStatistics(player: david)

		#expect(stats.gamesPlayed == 0)
		#expect(stats.averagePoints == nil)
		#expect(stats.winRate == nil)
		#expect(stats.bestGame == nil)
		#expect(stats.skulls == 0)
	}

	@Test func ranksByChosenMetric() {
		let stats = [anna, ben, clara].map(PlayerStatistics.init(player:))

		// Clara: 1 game, 205 avg. Ben: 2 games, 177.5 avg. Anna: 2 games, 150 avg.
		#expect(stats.ranked(by: .average).map(\.name) == ["Clara", "Ben", "Anna"])
		#expect(stats.ranked(by: .points).map(\.name) == ["Ben", "Anna", "Clara"])
		// Everyone has one win: tie broken by average.
		#expect(stats.ranked(by: .wins).map(\.name) == ["Clara", "Ben", "Anna"])
		// Anna and Ben both played two games: tie broken by wins, then average.
		#expect(stats.ranked(by: .games).map(\.name) == ["Ben", "Anna", "Clara"])
		// Anna 4, Ben 3, Clara 0 (the running game doesn't count).
		#expect(stats.ranked(by: .skulls).map(\.name) == ["Anna", "Ben", "Clara"])
	}
}
