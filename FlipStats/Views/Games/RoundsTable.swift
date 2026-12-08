import SwiftUI

/// Points and skull changes of every round as a table: one column per player (play order), one row per round.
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
						let received = participant.receivedSkulls(inRound: round)
						let removed = participant.removedSkulls(inRound: round)

						cell(round: round) {
							HStack(spacing: 4) {
								if received > 0 {
									Text("+\(received)💀")
										.font(.caption2)
										.foregroundStyle(.secondary)
								}

								if removed > 0 {
									Text("−\(removed)💀")
										.font(.caption2)
										.foregroundStyle(Color.flipCoral)
								}

								Text("\(points)")
									.foregroundStyle(points == 0 ? Color.flipCoral : Color.primary)
							}
							.accessibilityElement(children: .ignore)
							.accessibilityLabel(cellLabel(points: points, received: received, removed: removed))
							.accessibilityIdentifier("roundCell-\(round)-\(participant.order)")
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

			if game.hasSkulls {
				GridRow {
					Text("💀")
						.accessibilityLabel("Totenköpfe")

					ForEach(participants) { participant in
						Text("\(participant.skullCount)")
							.foregroundStyle(participant.skullCount > 0 ? Color.primary : Color.secondary)
							.accessibilityIdentifier("skullTotal-\(participant.displayName)")
					}
				}
				.font(.subheadline)
			}
		}
		.monospacedDigit()
		.padding(.vertical, 6)
	}

	private func cellLabel(points: Int, received: Int, removed: Int) -> String {
		var parts = [Formatting.points(points)]

		if received > 0 {
			parts.append("\(Formatting.skulls(received)) erhalten")
		}

		if removed > 0 {
			parts.append("\(Formatting.skulls(removed)) entfernt")
		}

		return parts.joined(separator: ", ")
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
