import SwiftUI

/// Enters (or edits) the points of all players for one round.
struct RoundEntryView: View {
	@Environment(\.dismiss) private var dismiss

	let game: Game
	/// The round to edit; `nil` adds a new round.
	let round: Int?
	/// Called after saving; the flag tells whether a new round was added.
	let onSave: (Bool) -> Void

	private let participants: [GameParticipant]

	@State private var entries: [String]
	@State private var isConfirmingDelete = false
	@FocusState private var focusedIndex: Int?

	private static let maximumDigits = 3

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
	}

	private var roundNumber: Int {
		(round ?? game.roundCount) + 1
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

		return HStack(spacing: 12) {
			PlayerAvatar(participant: participant, size: 32)

			VStack(alignment: .leading, spacing: 2) {
				Text(participant.displayName)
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
			game.updateRound(round, points: points)
		} else {
			game.addRound(points)
		}

		onSave(round == nil)
		dismiss()
	}
}
