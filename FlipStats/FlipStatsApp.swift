import SwiftData
import SwiftUI

@main
struct FlipStatsApp: App {
	private let container: ModelContainer

	init() {
		// Before the store opens, so a failure there is reported too.
		CrashReporter.start()
		container = Self.makeContainer()
	}

	private static func makeContainer() -> ModelContainer {
		let arguments = ProcessInfo.processInfo.arguments
		let schema = Schema([Player.self, Game.self, GameParticipant.self])
		let configuration = ModelConfiguration(
			schema: schema,
			isStoredInMemoryOnly: arguments.contains("--uitesting")
		)

		do {
			let container = try ModelContainer(for: schema, configurations: configuration)

			if arguments.contains("--sample-data") {
				SampleData.insert(into: container.mainContext)
			}

			return container
		} catch {
			fatalError("Could not create the model container: \(error)")
		}
	}

	var body: some Scene {
		WindowGroup {
			RootView()
		}
		.modelContainer(container)
	}
}
