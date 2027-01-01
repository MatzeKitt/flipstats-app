import SwiftData
import SwiftUI

struct StatisticsView: View {
	@Query private var players: [Player]
	@Query private var games: [Game]

	@State private var sortOrder: StatisticsSortOrder = .wins

	private var finishedGames: [Game] {
		games.filter(\.isFinished)
	}

	private var statistics: [PlayerStatistics] {
		players.map(PlayerStatistics.init(player:)).ranked(by: sortOrder)
	}

	/// Highest total a single participant reached in a finished game.
	private var record: GameParticipant? {
		finishedGames
			.flatMap(\.participants)
			.max { $0.total < $1.total }
	}

	var body: some View {
		NavigationStack {
			List {
				if finishedGames.isEmpty {
					ContentUnavailableView {
						Label("Noch keine Statistik", systemImage: "chart.bar")
					} description: {
						Text("Sobald ein Spiel beendet ist, erscheinen hier Siege, Punkte und Durchschnittswerte.")
					}
					.listRowBackground(Color.clear)
				} else {
					overviewSection
					rankingSection
				}
			}
			.navigationTitle("Statistik")
		}
	}

	private var overviewSection: some View {
		Section {
			HStack {
				MetricView(value: "\(finishedGames.count)", title: "Spiele")
				Divider()
				MetricView(value: "\(finishedGames.reduce(0) { $0 + $1.roundCount })", title: "Runden")
				Divider()
				MetricView(value: record.map { "\($0.total)" } ?? "–", title: "Rekord")
			}
			.padding(.vertical, 4)
		} footer: {
			if let record {
				Text("Rekord: \(record.displayName) mit \(Formatting.points(record.total, dative: true)) in einem Spiel. Gezählt werden nur beendete Spiele.")
			}
		}
	}

	/// The picker has its own section: as a row above the players, it would cut off their rounded background.
	@ViewBuilder
	private var rankingSection: some View {
		Section {
			Picker("Sortierung", selection: $sortOrder.animation()) {
				ForEach(StatisticsSortOrder.allCases) { order in
					Text(order.title)
						.accessibilityLabel(order.accessibilityTitle)
						.tag(order)
				}
			}
			.pickerStyle(.segmented)
			.listRowBackground(Color.clear)
			.listRowInsets(EdgeInsets())
		} header: {
			Text("Rangliste")
		}
		.listSectionSpacing(.compact)

		Section {
			ForEach(Array(statistics.enumerated()), id: \.element.id) { index, entry in
				PlayerStatisticsRow(rank: index + 1, statistics: entry, highlighted: sortOrder)
			}
		}
	}
}

private struct PlayerStatisticsRow: View {
	let rank: Int
	let statistics: PlayerStatistics
	let highlighted: StatisticsSortOrder

	var body: some View {
		VStack(alignment: .leading, spacing: 10) {
			HStack(spacing: 12) {
				Text("\(rank).")
					.font(.subheadline.monospacedDigit().weight(.semibold))
					.foregroundStyle(.secondary)
					.frame(width: 26, alignment: .leading)

				PlayerAvatar(name: statistics.name, style: statistics.avatar)

				Text(statistics.name)
					.font(.headline)

				Spacer()

				if statistics.gamesPlayed > 0 {
					Text("\(Formatting.percent(statistics.winRate)) Siegquote")
						.font(.caption)
						.foregroundStyle(.secondary)
				}
			}

			HStack {
				MetricView(value: "\(statistics.gamesPlayed)", title: "Spiele", isHighlighted: highlighted == .games)
				MetricView(value: "\(statistics.wins)", title: "Siege", isHighlighted: highlighted == .wins)
				MetricView(value: "\(statistics.totalPoints)", title: "Punkte", isHighlighted: highlighted == .points)
				MetricView(value: Formatting.average(statistics.averagePoints), title: "Ø / Spiel", isHighlighted: highlighted == .average)
				MetricView(value: "\(statistics.skulls)", title: "💀", isHighlighted: highlighted == .skulls)
					.accessibilityLabel(Formatting.skulls(statistics.skulls))
			}
		}
		.padding(.vertical, 4)
		.accessibilityElement(children: .combine)
		.accessibilityIdentifier("statistics-\(statistics.name)")
	}
}

private struct MetricView: View {
	let value: String
	let title: String
	var isHighlighted = false

	var body: some View {
		VStack(spacing: 2) {
			Text(value)
				.font(.title3.monospacedDigit().weight(.semibold))
				.foregroundStyle(isHighlighted ? Color.accentColor : Color.primary)
				.contentTransition(.numericText())
			Text(title)
				.font(.caption)
				.foregroundStyle(.secondary)
		}
		.frame(maxWidth: .infinity)
	}
}

#Preview {
	StatisticsView()
		.modelContainer(SampleData.previewContainer)
}
