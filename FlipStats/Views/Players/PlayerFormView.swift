import SwiftData
import SwiftUI

/// Creates a new player or edits name and avatar of an existing one.
struct PlayerFormView: View {
	@Environment(\.dismiss) private var dismiss
	@Environment(\.modelContext) private var modelContext
	@Query private var players: [Player]

	let player: Player?

	@State private var name: String
	@State private var avatar: AvatarStyle
	@FocusState private var isNameFocused: Bool

	init(player: Player?) {
		self.player = player
		_name = State(initialValue: player?.name ?? "")
		_avatar = State(initialValue: player?.avatar ?? AvatarStyle())
	}

	private var trimmedName: String {
		Player.normalizedName(name)
	}

	private var isDuplicate: Bool {
		players.contains { $0 != player && $0.hasName(trimmedName) }
	}

	private var canSave: Bool {
		!trimmedName.isEmpty && !isDuplicate
	}

	var body: some View {
		NavigationStack {
			Form {
				Section {
					NavigationLink {
						AvatarPickerView(name: trimmedName, avatar: $avatar)
					} label: {
						HStack(spacing: 16) {
							PlayerAvatar(name: trimmedName, style: avatar, size: 64)

							VStack(alignment: .leading, spacing: 2) {
								Text("Avatar")
									.font(.headline)
								Text(avatar.isCustom ? "Ändern" : "Emoji, Memoji, Foto oder mit Text erzeugen")
									.font(.subheadline)
									.foregroundStyle(.secondary)
							}
						}
						.padding(.vertical, 4)
					}
					.accessibilityIdentifier("avatarButton")
				}

				Section {
					TextField("Name", text: $name)
						.focused($isNameFocused)
						.textInputAutocapitalization(.words)
						.autocorrectionDisabled()
						.submitLabel(.done)
						.onSubmit(save)
						.accessibilityIdentifier("playerNameField")
				} footer: {
					if isDuplicate {
						Text("Es gibt bereits einen Spieler mit diesem Namen.")
							.foregroundStyle(.red)
					}
				}
			}
			.navigationTitle(player == nil ? "Neuer Spieler" : "Spieler bearbeiten")
			.navigationBarTitleDisplayMode(.inline)
			.toolbar {
				ToolbarItem(placement: .cancellationAction) {
					Button("Abbrechen") {
						dismiss()
					}
				}

				ToolbarItem(placement: .confirmationAction) {
					Button("Speichern", action: save)
						.disabled(!canSave)
						.accessibilityIdentifier("savePlayerButton")
				}
			}
			.onAppear {
				if player == nil, name.isEmpty {
					isNameFocused = true
				}
			}
		}
		.presentationDetents([.large])
	}

	private func save() {
		guard canSave else {
			return
		}

		if let player {
			player.name = trimmedName
			player.avatar = avatar
		} else {
			let player = Player(name: trimmedName)
			player.avatar = avatar
			modelContext.insert(player)
		}

		dismiss()
	}
}

#Preview {
	PlayerFormView(player: nil)
		.modelContainer(SampleData.previewContainer)
}
