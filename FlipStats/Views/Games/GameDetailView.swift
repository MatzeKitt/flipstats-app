import SwiftData
import SwiftUI

struct GameDetailView: View {
	@Environment(\.verticalSizeClass) private var verticalSizeClass

	let game: Game

	@State private var roundEditor: RoundEditorContext?
	@State private var shouldOfferFinish = false
	@State private var isShowingFinishPrompt = false

	/// An iPhone in landscape shows the totals in big numbers instead of the details.
	private var isScoreboard: Bool {
		verticalSizeClass == .compact
	}

	var body: some View {
		// The container keeps its identity when the device rotates, so an open sheet stays open.
		ZStack {
			if isScoreboard {
				ScoreboardView(game: game)
			} else {
				details
			}
		}
		.navigationTitle(game.createdAt.formatted(.dateTime.day().month().year()))
		.navigationBarTitleDisplayMode(.inline)
		.toolbar(isScoreboard ? .hidden : .automatic, for: .tabBar)
		.toolbar {
			if isScoreboard, !game.isFinished {
				ToolbarItem(placement: .primaryAction) {
					Button {
						roundEditor = RoundEditorContext(round: nil)
					} label: {
						Text("Runde \(game.roundCount + 1) eintragen")
					}
					.accessibilityIdentifier("addRoundButton")
				}
			}

			ToolbarItem(placement: .primaryAction) {
				Menu("Mehr", systemImage: "ellipsis.circle") {
					if game.isFinished {
						Button("Spiel fortsetzen", systemImage: "play.fill") {
							game.reopen()
						}
					} else {
						Button("Spiel beenden", systemImage: "flag.checkered") {
							game.finish()
						}
						.disabled(game.roundCount == 0)
					}
				}
				.accessibilityIdentifier("gameMenu")
			}
		}
		.sheet(item: $roundEditor, onDismiss: offerFinishIfNeeded) { context in
			RoundEntryView(game: game, round: context.round) { isNewRound in
				shouldOfferFinish = isNewRound && game.hasReachedTarget && !game.isFinished
			}
		}
		.alert("Zielpunktzahl erreicht", isPresented: $isShowingFinishPrompt) {
			Button("Spiel beenden") {
				game.finish()
			}
			Button("Weiterspielen", role: .cancel) {}
		} message: {
			Text(finishMessage)
		}
	}

	private var details: some View {
		List {
			statusSection

			Section("Stand") {
				ForEach(Array(game.standings.enumerated()), id: \.element.id) { rank, participant in
					StandingRow(
						rank: rank + 1,
						participant: participant,
						game: game,
						isStarting: participant == game.nextStartingParticipant
					)
				}
			}

			Section {
				if game.roundCount == 0 {
					Text("Noch keine Runde gespielt.")
						.foregroundStyle(.secondary)
				} else {
					RoundsTable(game: game) { round in
						roundEditor = RoundEditorContext(round: round)
					}
				}
			} header: {
				Text("Runden")
			} footer: {
				if game.roundCount > 0 {
					Text("Tippe auf eine Runde, um Punkte und Totenköpfe zu bearbeiten oder die Runde zu löschen.")
				}
			}
		}
		.safeAreaInset(edge: .bottom) {
			if !game.isFinished {
				Button {
					roundEditor = RoundEditorContext(round: nil)
				} label: {
					Label("Runde \(game.roundCount + 1) eintragen", systemImage: "plus")
						.font(.headline)
						.frame(maxWidth: .infinity)
				}
				.prominentButtonStyle()
				.controlSize(.large)
				.padding(.horizontal)
				.padding(.vertical, 8)
				.accessibilityIdentifier("addRoundButton")
			}
		}
	}

	@ViewBuilder
	private var statusSection: some View {
		if game.isFinished, !game.winners.isEmpty {
			Section {
				HStack(spacing: 14) {
					Image(systemName: "trophy.fill")
						.font(.largeTitle)
						.foregroundStyle(LinearGradient(colors: [.flipYellow, .flipCoral], startPoint: .top, endPoint: .bottom))

					VStack(alignment: .leading, spacing: 2) {
						Text(game.winners.count > 1 ? "Unentschieden" : "Gewinner")
							.font(.caption.weight(.semibold))
							.foregroundStyle(.secondary)
							.textCase(.uppercase)
						Text(Formatting.names(game.winners.map(\.displayName)))
							.font(.title2.bold())
						Text("\(Formatting.points(game.highestTotal ?? 0)) nach \(Formatting.rounds(game.roundCount))")
							.font(.subheadline)
							.foregroundStyle(.secondary)
					}
				}
				.padding(.vertical, 4)
				.accessibilityElement(children: .combine)
				.accessibilityIdentifier("winnerBanner")
			}
		} else if game.hasReachedTarget {
			Section {
				VStack(alignment: .leading, spacing: 10) {
					Label("Die Zielpunktzahl von \(game.targetScore) ist erreicht.", systemImage: "flag.checkered")
						.font(.subheadline.weight(.medium))
					Button("Spiel beenden") {
						game.finish()
					}
					.buttonStyle(.bordered)
				}
				.padding(.vertical, 4)
			}
		}
	}

	private var finishMessage: String {
		let leaders = game.leaders.map(\.displayName)

		if leaders.count > 1 {
			return "\(Formatting.names(leaders)) liegen gleichauf. Bei Gleichstand wird üblicherweise eine weitere Runde gespielt."
		}

		return "\(Formatting.names(leaders)) führt mit \(Formatting.points(game.highestTotal ?? 0, dative: true)). Spiel jetzt beenden?"
	}

	private func offerFinishIfNeeded() {
		if shouldOfferFinish {
			shouldOfferFinish = false
			isShowingFinishPrompt = true
		}
	}
}

/// Identifies which round the entry sheet edits; `nil` adds a new round.
private struct RoundEditorContext: Identifiable {
	let id = UUID()
	let round: Int?
}

private struct StandingRow: View {
	let rank: Int
	let participant: GameParticipant
	let game: Game
	/// Whether the participant begins the next round.
	let isStarting: Bool

	private var isLeader: Bool {
		game.roundCount > 0 && participant.total == game.highestTotal
	}

	private var lastRoundPoints: Int? {
		game.roundCount > 0 ? participant.score(inRound: game.roundCount - 1) : nil
	}

	var body: some View {
		HStack(spacing: 12) {
			Text("\(rank).")
				.font(.subheadline.monospacedDigit().weight(.semibold))
				.foregroundStyle(.secondary)
				.frame(width: 26, alignment: .leading)

			PlayerAvatar(participant: participant)

			VStack(alignment: .leading, spacing: 6) {
				HStack(spacing: 6) {
					Text(participant.displayName)
						.font(.body.weight(isLeader ? .semibold : .regular))

					if isLeader {
						Image(systemName: game.isFinished ? "trophy.fill" : "crown.fill")
							.foregroundStyle(Color.flipCoral)
							.font(.caption)
					}

					if participant.skullCount > 0 {
						Text(Formatting.skullIcons(participant.skullCount))
							.font(.caption)
							.accessibilityLabel(Formatting.skulls(participant.skullCount))
					}

					if isStarting {
						StartingPlayerBadge()
					}
				}

				ProgressView(value: Double(min(participant.total, game.targetScore)), total: Double(game.targetScore))
					.tint(isLeader ? Color.flipCoral : Color.accentColor)
			}

			VStack(alignment: .trailing, spacing: 2) {
				Text("\(participant.total)")
					.font(.title3.monospacedDigit().bold())
					.accessibilityIdentifier("total-\(participant.displayName)")

				if let lastRoundPoints {
					Text("+\(lastRoundPoints)")
						.font(.caption.monospacedDigit())
						.foregroundStyle(lastRoundPoints == 0 ? Color.flipCoral : Color.secondary)
				}
			}
			.frame(minWidth: 50, alignment: .trailing)
		}
		.padding(.vertical, 2)
		.startingPlayerRowBackground(isStarting)
	}
}

#Preview {
	NavigationStack {
		GameDetailView(game: try! SampleData.previewContainer.mainContext.fetch(FetchDescriptor<Game>()).first!)
	}
	.modelContainer(SampleData.previewContainer)
}
