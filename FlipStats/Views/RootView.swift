import SwiftUI

struct RootView: View {
	var body: some View {
		TabView {
			GamesView()
				.tabItem { Label("Spiele", systemImage: "rectangle.stack.fill") }

			PlayersView()
				.tabItem { Label("Spieler", systemImage: "person.2.fill") }

			StatisticsView()
				.tabItem { Label("Statistik", systemImage: "chart.bar.fill") }
		}
	}
}

#Preview {
	RootView()
		.modelContainer(SampleData.previewContainer)
}
