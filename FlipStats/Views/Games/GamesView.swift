import SwiftData
import SwiftUI

struct GamesView: View {
	@Environment(\.modelContext) private var modelContext
	@Query(sort: \Game.createdAt, order: .reverse) private var games: [Game]

	@State private var path: [Game] = []
	@State private var isCreatingGame = false
	@State private var isShowingSettings = false
	@State private var gameToDelete: Game?

	private var runningGames: [Game] {
		games.filter { !$0.isFinished }
	}

	private var finishedGames: [Game] {
		games.filter(\.isFinished)
	}

	var body: some View {
		NavigationStack(path: $path) {
			List {
				if !runningGames.isEmpty {
					Section("Laufende Spiele") {
						rows(for: runningGames)
					}
				}

				if !finishedGames.isEmpty {
					Section("Beendete Spiele") {
						rows(for: finishedGames)
					}
				}
			}
			.overlay {
				if games.isEmpty {
					ContentUnavailableView {
						Label("Noch keine Spiele", systemImage: "rectangle.stack")
					} description: {
						Text("Starte ein neues Spiel und trage die Punkte jeder Runde ein.")
					} actions: {
						Button("Neues Spiel starten") {
							isCreatingGame = true
						}
						.prominentButtonStyle()
					}
				}
			}
			.navigationTitle("Spiele")
			.navigationDestination(for: Game.self) { game in
				GameDetailView(game: game)
			}
			.toolbar {
				ToolbarItem(placement: .topBarLeading) {
					Button("Einstellungen", systemImage: "gearshape") {
						isShowingSettings = true
					}
					.accessibilityIdentifier("settingsButton")
				}
				ToolbarItem(placement: .primaryAction) {
					Button("Neues Spiel", systemImage: "plus") {
						isCreatingGame = true
					}
					.accessibilityIdentifier("newGameButton")
				}
			}
			.sheet(isPresented: $isShowingSettings) {
				SettingsView()
			}
			.sheet(isPresented: $isCreatingGame) {
				NewGameView { game in
					path = [game]
				}
			}
			.confirmationDialog(
				"Spiel löschen?",
				isPresented: Binding(
					get: { gameToDelete != nil },
					set: { if !$0 { gameToDelete = nil } }
				),
				titleVisibility: .visible,
				presenting: gameToDelete
			) { game in
				Button("Spiel löschen", role: .destructive) {
					modelContext.delete(game)
				}
			} message: { _ in
				Text("Alle Runden dieses Spiels werden gelöscht und fließen nicht mehr in die Statistik ein.")
			}
		}
	}

	private func rows(for games: [Game]) -> some View {
		ForEach(games) { game in
			NavigationLink(value: game) {
				GameRow(game: game)
			}
			.swipeActions {
				Button("Löschen", systemImage: "trash", role: .destructive) {
					gameToDelete = game
				}
			}
		}
	}
}

private struct GameRow: View {
	let game: Game

	var body: some View {
		VStack(alignment: .leading, spacing: 4) {
			Text(Formatting.names(game.orderedParticipants.map(\.displayName)))
				.font(.headline)
				.lineLimit(2)

			HStack(spacing: 6) {
				Text(game.createdAt, format: .dateTime.day().month().year())
				Text("·")
				Text(Formatting.rounds(game.roundCount))
			}
			.font(.subheadline)
			.foregroundStyle(.secondary)

			if let summary {
				Label(summary, systemImage: game.isFinished ? "trophy.fill" : "crown.fill")
					.font(.subheadline.weight(.medium))
					.foregroundStyle(game.isFinished ? Color.flipCoral : Color.accentColor)
			}
		}
		.padding(.vertical, 2)
	}

	private var summary: String? {
		let names = (game.isFinished ? game.winners : game.leaders).map(\.displayName)

		guard !names.isEmpty, let total = game.highestTotal else {
			return nil
		}

		return "\(Formatting.names(names)) · \(Formatting.points(total))"
	}
}

#Preview {
	GamesView()
		.modelContainer(SampleData.previewContainer)
}
