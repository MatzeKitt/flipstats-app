import SwiftUI

/// Points of every round as a table: one column per player (play order), one row per round.
/// Fills the available width and scrolls horizontally once there are too many players.
struct RoundsTable: View {
	let game: Game
	let onSelectRound: (Int) -> Void

	var body: some View {
		ViewThatFits(in: .horizontal) {
			table(stretchesColumns: true)

			ScrollView(.horizontal, showsIndicators: false) {
				table(stretchesColumns: false)
			}
		}
	}

	private func table(stretchesColumns: Bool) -> some View {
		let participants = game.orderedParticipants

		return Grid(alignment: .trailing, horizontalSpacing: 18, verticalSpacing: 10) {
			GridRow {
				Text("Runde")
					.gridColumnAlignment(.leading)

				ForEach(participants) { participant in
					Text(participant.displayName)
						.lineLimit(1)
						.frame(minWidth: 44, maxWidth: stretchesColumns ? .infinity : 90, alignment: .trailing)
				}
			}
			.font(.caption.weight(.semibold))
			.foregroundStyle(.secondary)

			Divider()

			ForEach(0..<game.roundCount, id: \.self) { round in
				GridRow {
					cell(round: round) {
						Text("\(round + 1)")
							.foregroundStyle(.secondary)
					}

					ForEach(participants) { participant in
						let points = participant.score(inRound: round) ?? 0

						cell(round: round) {
							Text("\(points)")
								.foregroundStyle(points == 0 ? Color.flipCoral : Color.primary)
						}
					}
				}
			}

			Divider()

			GridRow {
				Text("Σ")

				ForEach(participants) { participant in
					Text("\(participant.total)")
				}
			}
			.fontWeight(.bold)
		}
		.monospacedDigit()
		.padding(.vertical, 6)
	}

	private func cell<Content: View>(round: Int, @ViewBuilder content: () -> Content) -> some View {
		content()
			.frame(minHeight: 28)
			.contentShape(Rectangle())
			.onTapGesture {
				onSelectRound(round)
			}
	}
}
