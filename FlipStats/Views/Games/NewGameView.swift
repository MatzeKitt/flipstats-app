import SwiftData
import SwiftUI

/// Picks the players of a new game and their play order (drag and drop).
struct NewGameView: View {
	@Environment(\.dismiss) private var dismiss
	@Environment(\.modelContext) private var modelContext
	@Query private var players: [Player]

	let onCreate: (Game) -> Void

	@State private var selectedPlayers: [Player] = []
	@State private var targetScore = Game.defaultTargetScore
	@State private var newPlayerName = ""

	private static let minimumPlayers = 2

	private var availablePlayers: [Player] {
		players
			.filter { !selectedPlayers.contains($0) }
			.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
	}

	private var canCreate: Bool {
		selectedPlayers.count >= Self.minimumPlayers
	}

	var body: some View {
		NavigationStack {
			List {
				Section {
					if selectedPlayers.isEmpty {
						Text("Tippe unten auf Spieler, um sie hinzuzufügen.")
							.foregroundStyle(.secondary)
					}

					ForEach(Array(selectedPlayers.enumerated()), id: \.element.id) { index, player in
						HStack(spacing: 12) {
							Text("\(index + 1)")
								.font(.subheadline.monospacedDigit().weight(.semibold))
								.foregroundStyle(.secondary)
								.frame(width: 20)
							PlayerAvatar(player: player, size: 30)
							Text(player.name)
								.accessibilityIdentifier("selectedPlayer-\(player.name)")

							Spacer()

							Button("Entfernen", systemImage: "minus.circle.fill") {
								withAnimation {
									selectedPlayers.removeAll { $0 == player }
								}
							}
							.labelStyle(.iconOnly)
							.buttonStyle(.borderless)
							.foregroundStyle(Color.flipCoral)
							.font(.title3)
							.accessibilityIdentifier("removePlayer-\(player.name)")

							Image(systemName: "line.3.horizontal")
								.foregroundStyle(.tertiary)
								.accessibilityHidden(true)
						}
					}
					.onMove { source, destination in
						selectedPlayers.move(fromOffsets: source, toOffset: destination)
					}
				} header: {
					Text("Reihenfolge")
				} footer: {
					Text("Halte einen Spieler gedrückt und ziehe ihn, um die Reihenfolge zu ändern. Mindestens \(Self.minimumPlayers) Spieler.")
				}

				Section("Verfügbare Spieler") {
					ForEach(availablePlayers) { player in
						Button {
							withAnimation {
								selectedPlayers.append(player)
							}
						} label: {
							HStack(spacing: 12) {
								Image(systemName: "plus.circle.fill")
									.foregroundStyle(Color.accentColor)
									.font(.title3)
								PlayerAvatar(player: player, size: 30)
								Text(player.name)
									.foregroundStyle(Color.primary)
							}
							.frame(maxWidth: .infinity, alignment: .leading)
							.contentShape(Rectangle())
						}
						.buttonStyle(.plain)
						.accessibilityIdentifier("availablePlayer-\(player.name)")
					}

					HStack(spacing: 12) {
						TextField("Neuen Spieler anlegen", text: $newPlayerName)
							.textInputAutocapitalization(.words)
							.autocorrectionDisabled()
							.submitLabel(.done)
							.onSubmit(addNewPlayer)
							.accessibilityIdentifier("newPlayerNameField")

						Button("Hinzufügen", systemImage: "person.badge.plus", action: addNewPlayer)
							.labelStyle(.iconOnly)
							.disabled(Player.normalizedName(newPlayerName).isEmpty)
					}
				}

				Section {
					Stepper(value: $targetScore, in: 50...1000, step: 50) {
						LabeledContent("Zielpunktzahl", value: Formatting.points(targetScore))
					}
				} footer: {
					Text("Erreicht jemand am Ende einer Runde diese Punktzahl, endet das Spiel.")
				}
			}
			.task {
				await AvatarImageCache.preload(players.compactMap(\.avatarImageData))
			}
			.navigationTitle("Neues Spiel")
			.navigationBarTitleDisplayMode(.inline)
			.toolbar {
				ToolbarItem(placement: .cancellationAction) {
					Button("Abbrechen") {
						dismiss()
					}
				}

				ToolbarItem(placement: .confirmationAction) {
					Button("Starten", action: createGame)
						.disabled(!canCreate)
						.accessibilityIdentifier("startGameButton")
				}
			}
		}
	}

	private func addNewPlayer() {
		let name = Player.normalizedName(newPlayerName)

		guard !name.isEmpty else {
			return
		}

		let player: Player

		if let existing = players.first(where: { $0.hasName(name) }) {
			player = existing
		} else {
			player = Player(name: name)
			modelContext.insert(player)
		}

		if !selectedPlayers.contains(player) {
			withAnimation {
				selectedPlayers.append(player)
			}
		}

		newPlayerName = ""
	}

	private func createGame() {
		guard canCreate else {
			return
		}

		let game = Game.create(players: selectedPlayers, targetScore: targetScore, in: modelContext)
		dismiss()
		onCreate(game)
	}
}

#Preview {
	NewGameView { _ in }
		.modelContainer(SampleData.previewContainer)
}
