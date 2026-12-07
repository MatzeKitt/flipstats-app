import SwiftData
import SwiftUI

struct PlayersView: View {
	@Environment(\.modelContext) private var modelContext
	@Query private var players: [Player]

	@State private var isAddingPlayer = false
	@State private var playerToEdit: Player?
	@State private var playerToDelete: Player?

	private var sortedPlayers: [Player] {
		players.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
	}

	var body: some View {
		NavigationStack {
			List {
				ForEach(sortedPlayers) { player in
					Button {
						playerToEdit = player
					} label: {
						HStack(spacing: 12) {
							PlayerAvatar(player: player)

							VStack(alignment: .leading, spacing: 2) {
								Text(player.name)
									.font(.body)
								Text(Formatting.games(player.participations.count))
									.font(.caption)
									.foregroundStyle(.secondary)
							}
						}
						.frame(maxWidth: .infinity, alignment: .leading)
						.contentShape(Rectangle())
					}
					.buttonStyle(.plain)
					.swipeActions {
						Button("Löschen", systemImage: "trash", role: .destructive) {
							playerToDelete = player
						}
					}
				}
			}
			.overlay {
				if players.isEmpty {
					ContentUnavailableView {
						Label("Keine Spieler", systemImage: "person.2")
					} description: {
						Text("Lege die Spieler an, die bei Flip 7 mitspielen.")
					} actions: {
						Button("Ersten Spieler anlegen") {
							isAddingPlayer = true
						}
						.prominentButtonStyle()
					}
				}
			}
			.navigationTitle("Spieler")
			.toolbar {
				ToolbarItem(placement: .primaryAction) {
					Button("Spieler anlegen", systemImage: "plus") {
						isAddingPlayer = true
					}
					.accessibilityIdentifier("addPlayerButton")
				}
			}
			.sheet(isPresented: $isAddingPlayer) {
				PlayerFormView(player: nil)
			}
			.sheet(item: $playerToEdit) { player in
				PlayerFormView(player: player)
			}
			.confirmationDialog(
				"Spieler löschen?",
				isPresented: Binding(
					get: { playerToDelete != nil },
					set: { if !$0 { playerToDelete = nil } }
				),
				titleVisibility: .visible,
				presenting: playerToDelete
			) { player in
				Button("„\(player.name)“ löschen", role: .destructive) {
					modelContext.delete(player)
				}
			} message: { _ in
				Text("Vergangene Spiele bleiben erhalten, der Spieler taucht aber nicht mehr in der Statistik auf.")
			}
		}
	}
}

#Preview {
	PlayersView()
		.modelContainer(SampleData.previewContainer)
}
