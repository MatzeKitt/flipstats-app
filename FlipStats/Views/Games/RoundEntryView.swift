import SwiftUI

/// Enters (or edits) the points and skulls of all players for one round.
struct RoundEntryView: View {
	@Environment(\.dismiss) private var dismiss

	let game: Game
	/// The round to edit; `nil` adds a new round.
	let round: Int?
	/// Called after saving; the flag tells whether a new round was added.
	let onSave: (Bool) -> Void

	private let participants: [GameParticipant]

	@State private var entries: [String]
	/// Skulls everyone has at the end of the round.
	@State private var skulls: [Int]
	@State private var isConfirmingDelete = false
	@FocusState private var focusedIndex: Int?

	private static let maximumDigits = 3
	private static let maximumSkulls = 20

	init(game: Game, round: Int?, onSave: @escaping (Bool) -> Void) {
		self.game = game
		self.round = round
		self.onSave = onSave

		let participants = game.orderedParticipants
		self.participants = participants
		_entries = State(initialValue: participants.map { participant in
			guard let round, let points = participant.score(inRound: round) else {
				return ""
			}

			return String(points)
		})
		_skulls = State(initialValue: participants.map { participant in
			participant.skullCount(afterRound: round ?? game.roundCount - 1)
		})
	}

	/// Index of the entered round.
	private var roundIndex: Int {
		round ?? game.roundCount
	}

	private var roundNumber: Int {
		roundIndex + 1
	}

	private var points: [Int] {
		entries.map { Int($0) ?? 0 }
	}

	var body: some View {
		NavigationStack {
			Form {
				Section {
					ForEach(participants.indices, id: \.self) { index in
						row(for: index)
					}
				} footer: {
					Text("Leere Felder zählen als 0 Punkte (z. B. wenn jemand ausgeschieden ist).")
				}

				Section {
					ForEach(participants.indices, id: \.self) { index in
						skullRow(for: index)
					}
				} header: {
					Text("Totenköpfe")
				} footer: {
					Text("Ein Totenkopf zeigt, dass jemand etwas Schlechtes getan hat, und bleibt in den nächsten Runden erhalten. Mit „–“ entfernst du einen, auch aus einer früheren Runde. Die Statistik zählt alle erhaltenen Totenköpfe.")
				}

				if round != nil {
					Section {
						Button("Runde löschen", role: .destructive) {
							isConfirmingDelete = true
						}
						.frame(maxWidth: .infinity)
					}
				}
			}
			.navigationTitle("Runde \(roundNumber)")
			.navigationBarTitleDisplayMode(.inline)
			.toolbar {
				ToolbarItem(placement: .cancellationAction) {
					Button("Abbrechen") {
						dismiss()
					}
				}

				ToolbarItem(placement: .confirmationAction) {
					Button("Speichern", action: save)
						.accessibilityIdentifier("saveRoundButton")
				}

				ToolbarItemGroup(placement: .keyboard) {
					Spacer()

					Button(isLastField ? "Fertig" : "Weiter") {
						advanceFocus()
					}
				}
			}
			.confirmationDialog("Runde \(roundNumber) löschen?", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
				Button("Runde löschen", role: .destructive) {
					if let round {
						game.removeRound(round)
					}

					dismiss()
				}
			}
			.onAppear {
				if round == nil {
					focusedIndex = 0
				}
			}
		}
	}

	private func row(for index: Int) -> some View {
		let participant = participants[index]
		let previousPoints = round.flatMap { participant.score(inRound: $0) } ?? 0
		let baseTotal = participant.total - previousPoints
		let newTotal = baseTotal + points[index]
		let isStarting = participant == game.startingParticipant(inRound: roundIndex)

		return HStack(spacing: 12) {
			PlayerAvatar(participant: participant, size: 32)

			VStack(alignment: .leading, spacing: 2) {
				HStack(spacing: 6) {
					Text(participant.displayName)

					if isStarting {
						StartingPlayerBadge()
					}
				}
				Text("Gesamt: \(baseTotal) → \(newTotal)")
					.font(.caption.monospacedDigit())
					.foregroundStyle(newTotal >= game.targetScore ? Color.flipCoral : Color.secondary)
			}

			Spacer()

			TextField("0", text: $entries[index])
				.keyboardType(.numberPad)
				.multilineTextAlignment(.trailing)
				.font(.title3.monospacedDigit())
				.frame(width: 80)
				.focused($focusedIndex, equals: index)
				.accessibilityIdentifier("scoreField-\(index)")
				.onChange(of: entries[index]) { _, newValue in
					let sanitized = String(newValue.filter(\.isASCII).filter(\.isNumber).prefix(Self.maximumDigits))

					if sanitized != newValue {
						entries[index] = sanitized
					}
				}
		}
		.contentShape(Rectangle())
		.onTapGesture {
			focusedIndex = index
		}
		.startingPlayerRowBackground(isStarting)
	}

	private func skullRow(for index: Int) -> some View {
		let participant = participants[index]
		let count = skulls[index]
		let change = count - participant.skullCount(afterRound: roundIndex - 1)

		return Stepper(value: $skulls[index], in: 0...max(Self.maximumSkulls, count)) {
			HStack(spacing: 12) {
				PlayerAvatar(participant: participant, size: 32)

				VStack(alignment: .leading, spacing: 2) {
					Text(participant.displayName)
					Text(skullSummary(count: count, change: change))
						.font(.caption)
						.foregroundStyle(change < 0 ? Color.flipCoral : Color.secondary)
				}
			}
		}
		.accessibilityValue(skullSummary(count: count, change: change, spoken: true))
		.accessibilityIdentifier("skullStepper-\(index)")
	}

	/// The skulls at the end of the round and how they changed in it, e.g. "💀💀 · +1".
	private func skullSummary(count: Int, change: Int, spoken: Bool = false) -> String {
		var parts = [count > 0 ? (spoken ? Formatting.skulls(count) : Formatting.skullIcons(count)) : "Keine"]

		if change > 0 {
			parts.append(spoken ? "\(change) neu" : "+\(change)")
		} else if change < 0 {
			parts.append(spoken ? "\(-change) entfernt" : "−\(-change)")
		}

		return parts.joined(separator: spoken ? ", " : " · ")
	}

	private var isLastField: Bool {
		(focusedIndex ?? 0) >= participants.count - 1
	}

	private func advanceFocus() {
		if let focusedIndex, focusedIndex < participants.count - 1 {
			self.focusedIndex = focusedIndex + 1
		} else {
			focusedIndex = nil
		}
	}

	private func save() {
		if let round {
			game.updateRound(round, points: points, skulls: skulls)
		} else {
			game.addRound(points, skulls: skulls)
		}

		onSave(round == nil)
		dismiss()
	}
}
