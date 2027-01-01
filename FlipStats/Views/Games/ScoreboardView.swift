import SwiftData
import SwiftUI

/// Everyone's total in numbers as big as the screen allows, to be read from across the table.
/// Players stay in play order, so they keep their place over the whole game.
struct ScoreboardView: View {
	let game: Game

	var body: some View {
		let participants = game.orderedParticipants
		let startingParticipant = game.nextStartingParticipant

		GeometryReader { geometry in
			let layout = ScoreboardLayout(
				count: participants.count,
				digits: participants.map { String($0.total).count }.max() ?? 1,
				size: geometry.size
			)

			VStack(spacing: ScoreboardLayout.spacing) {
				ForEach(0..<layout.rows, id: \.self) { row in
					HStack(spacing: ScoreboardLayout.spacing) {
						ForEach(participants.dropFirst(row * layout.columns).prefix(layout.columns)) { participant in
							ScoreboardCell(
								participant: participant,
								game: game,
								isStarting: participant == startingParticipant,
								fontSize: layout.fontSize
							)
						}
					}
				}
			}
		}
		.padding(.horizontal)
		.padding(.bottom, 8)
		.background(Color(uiColor: .systemGroupedBackground))
	}
}

/// Arranges the players in the number of columns that allows the biggest numbers.
struct ScoreboardLayout: Equatable {
	static let spacing: CGFloat = 10
	/// Height of a cell's name row, including the padding around the cell's content.
	static let headerHeight: CGFloat = 46
	static let horizontalPadding: CGFloat = 10

	/// Size of a rounded, bold, monospaced digit relative to the font size.
	private static let digitWidth: CGFloat = 0.68
	private static let lineHeight: CGFloat = 1.2
	private static let minimumFontSize: CGFloat = 20

	let columns: Int
	let rows: Int
	let fontSize: CGFloat

	init(count: Int, digits: Int, size: CGSize) {
		var best = (columns: 1, rows: max(count, 1), fontSize: CGFloat.zero)

		for columns in 1...max(count, 1) {
			let rows = (max(count, 1) + columns - 1) / columns
			let width = (size.width - CGFloat(columns - 1) * Self.spacing) / CGFloat(columns) - 2 * Self.horizontalPadding
			let height = (size.height - CGFloat(rows - 1) * Self.spacing) / CGFloat(rows) - Self.headerHeight
			let fontSize = min(width / (CGFloat(max(digits, 2)) * Self.digitWidth), height / Self.lineHeight)

			if fontSize > best.fontSize {
				best = (columns, rows, fontSize)
			}
		}

		columns = best.columns
		rows = best.rows
		fontSize = max(best.fontSize, Self.minimumFontSize)
	}
}

private struct ScoreboardCell: View {
	let participant: GameParticipant
	let game: Game
	let isStarting: Bool
	let fontSize: CGFloat

	private var isLeader: Bool {
		game.leaders.contains(participant)
	}

	var body: some View {
		VStack(spacing: 0) {
			HStack(spacing: 6) {
				PlayerAvatar(participant: participant, size: 24)

				Text(participant.displayName)
					.font(.headline)
					.lineLimit(1)
					.minimumScaleFactor(0.7)

				if isLeader {
					Image(systemName: game.isFinished ? "trophy.fill" : "crown.fill")
						.foregroundStyle(Color.flipCoral)
						.font(.caption)
						.accessibilityLabel(game.isFinished ? "Gewinner" : "Führt")
				}

				if participant.skullCount > 0 {
					Text(Formatting.skullIcons(participant.skullCount))
						.font(.caption)
						.lineLimit(1)
						.accessibilityLabel(Formatting.skulls(participant.skullCount))
				}

				if isStarting {
					StartingPlayerBadge()
				}
			}
			.frame(height: 30)
			// The row has a fixed height, so the numbers get the rest.
			.dynamicTypeSize(...DynamicTypeSize.xLarge)

			Text("\(participant.total)")
				.font(.system(size: fontSize, weight: .bold, design: .rounded).monospacedDigit())
				.foregroundStyle(isLeader ? Color.flipCoral : Color.primary)
				.lineLimit(1)
				.minimumScaleFactor(0.5)
				.contentTransition(.numericText())
				.frame(maxWidth: .infinity, maxHeight: .infinity)
				.accessibilityIdentifier("scoreboardTotal-\(participant.displayName)")
		}
		.padding(.horizontal, ScoreboardLayout.horizontalPadding)
		.padding(.vertical, 8)
		.background {
			RoundedRectangle(cornerRadius: 20, style: .continuous)
				.fill(Color(uiColor: .secondarySystemGroupedBackground))

			if isStarting {
				RoundedRectangle(cornerRadius: 20, style: .continuous)
					.fill(Color.accentColor.opacity(0.14))
					.strokeBorder(Color.accentColor, lineWidth: 2)
			}
		}
	}
}

#Preview(traits: .landscapeLeft) {
	ScoreboardView(game: try! SampleData.previewContainer.mainContext.fetch(FetchDescriptor<Game>()).first!)
		.modelContainer(SampleData.previewContainer)
}
