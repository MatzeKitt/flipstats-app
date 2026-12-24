import SwiftUI

struct SettingsView: View {
	@Environment(\.dismiss) private var dismiss
	@AppStorage(CrashReporter.enabledKey) private var sendsCrashReports = true

	var body: some View {
		NavigationStack {
			Form {
				Section {
					Toggle("Absturzberichte senden", isOn: $sendsCrashReports)
						.accessibilityIdentifier("crashReportsToggle")
				} footer: {
					Text("Stürzt die App ab, bekommt der Entwickler einen Bericht mit technischen Details, etwa der Stelle im Code, der App-Version und dem Gerätemodell.")
				}

				Section {
					LabeledContent("Version", value: version)
				}
			}
			.navigationTitle("Einstellungen")
			.navigationBarTitleDisplayMode(.inline)
			.toolbar {
				ToolbarItem(placement: .confirmationAction) {
					Button("Fertig") {
						dismiss()
					}
				}
			}
		}
	}

	private var version: String {
		Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
	}
}

#Preview {
	SettingsView()
}
