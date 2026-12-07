import Foundation
import SwiftData

/// Example players and games for previews and UI tests.
enum SampleData {
	@MainActor
	static func insert(into context: ModelContext) {
		let names = ["Anna", "Ben", "Clara", "David"]
		let players = names.map { Player(name: $0) }
		players.forEach(context.insert)
		players[1].avatar = AvatarStyle(emoji: "🦊", color: .yellow)
		players[3].avatar = AvatarStyle(emoji: "🎩", color: .violet)

		let calendar = Calendar.current

		let first = Game.create(
			players: [players[0], players[1], players[2]],
			createdAt: calendar.date(byAdding: .day, value: -6, to: .now) ?? .now,
			in: context
		)
		[[25, 0, 31], [42, 18, 0], [0, 37, 29], [61, 44, 23], [38, 52, 0], [41, 22, 64]].forEach(first.addRound)
		first.finish()

		let second = Game.create(
			players: [players[1], players[3], players[0], players[2]],
			createdAt: calendar.date(byAdding: .day, value: -2, to: .now) ?? .now,
			in: context
		)
		[[33, 21, 0, 40], [0, 48, 27, 19], [56, 30, 41, 0], [47, 0, 35, 52], [71, 39, 0, 28]].forEach(second.addRound)
		second.finish()

		let running = Game.create(players: [players[2], players[0], players[3]], in: context)
		[[18, 27, 0], [35, 0, 44]].forEach(running.addRound)
	}

	@MainActor
	static let previewContainer: ModelContainer = {
		do {
			let container = try ModelContainer(
				for: Player.self, Game.self, GameParticipant.self,
				configurations: ModelConfiguration(isStoredInMemoryOnly: true)
			)
			insert(into: container.mainContext)
			return container
		} catch {
			fatalError("Could not create the preview container: \(error)")
		}
	}()
}
