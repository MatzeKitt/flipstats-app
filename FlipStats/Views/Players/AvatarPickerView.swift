import PhotosUI
import SwiftUI

/// Chooses a player's avatar: emoji, Memoji/Genmoji, photo, generated image and background color.
struct AvatarPickerView: View {
	let name: String
	@Binding var avatar: AvatarStyle

	@State private var photoItem: PhotosPickerItem?
	@State private var isProcessing = false
	@State private var errorMessage: String?
	@State private var generationPrompt = ""
	@State private var generationStyle: AvatarGenerationStyle = .emoji
	@State private var isShowingGenerator = false

	private let emojiColumns = [GridItem(.adaptive(minimum: 44), spacing: 8)]
	private let colorColumns = [GridItem(.adaptive(minimum: 40), spacing: 12)]

	private static let previewID = "preview"

	var body: some View {
		ScrollViewReader { proxy in
			form
				.onChange(of: avatar.imageData) { _, newValue in
					if newValue != nil {
						withAnimation {
							proxy.scrollTo(Self.previewID, anchor: .top)
						}
					}
				}
				.onChange(of: errorMessage) { _, newValue in
					if newValue != nil {
						withAnimation {
							proxy.scrollTo(Self.previewID, anchor: .top)
						}
					}
				}
		}
	}

	private var form: some View {
		Form {
			previewSection
				.id(Self.previewID)
			colorSection
			ownImageSection
			generateSection

			ForEach(EmojiCatalog.groups) { group in
				Section(group.title) {
					LazyVGrid(columns: emojiColumns, spacing: 8) {
						ForEach(group.emojis, id: \.self) { emoji in
							emojiButton(emoji)
						}
					}
					.padding(.vertical, 4)
				}
			}
		}
		.navigationTitle("Avatar")
		.navigationBarTitleDisplayMode(.inline)
		.onChange(of: photoItem) { _, item in
			guard let item else {
				return
			}

			photoItem = nil
			Task {
				let data = try? await item.loadTransferable(type: Data.self)
				await applyImage(data)
			}
		}
		.modifier(AvatarGeneratorSheet(
			isPresented: $isShowingGenerator,
			prompt: generationPrompt,
			style: generationStyle
		) { data, isGlyph in
			Task {
				await applyImage(data, inset: isGlyph ? 0.08 : 0)
			}
		})
	}

	private var previewSection: some View {
		Section {
			VStack(spacing: 14) {
				PlayerAvatar(name: name, style: avatar, size: 120)
					.overlay {
						if isProcessing {
							ProgressView()
								.controlSize(.large)
								.frame(width: 120, height: 120)
								.background(.ultraThinMaterial, in: Circle())
						}
					}

				HStack(spacing: 12) {
					Button("Zufällig", systemImage: "dice.fill") {
						withAnimation {
							avatar = AvatarStyle(
								emoji: EmojiCatalog.all.randomElement(),
								color: AvatarColor.allCases.randomElement()
							)
						}
					}
					.accessibilityIdentifier("randomAvatarButton")

					Button("Initialen", systemImage: "textformat") {
						withAnimation {
							avatar = AvatarStyle(color: avatar.color)
						}
					}
					.disabled(avatar.imageData == nil && avatar.emoji == nil)
				}
				.buttonStyle(.bordered)

				if let errorMessage {
					Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
						.font(.footnote)
						.foregroundStyle(Color.flipCoral)
						.multilineTextAlignment(.center)
				}
			}
			.frame(maxWidth: .infinity)
			.padding(.vertical, 8)
		}
	}

	private var colorSection: some View {
		Section {
			LazyVGrid(columns: colorColumns, spacing: 12) {
				ForEach(AvatarColor.allCases) { color in
					let isSelected = (avatar.color ?? AvatarColor.defaultColor(for: name)) == color

					Button {
						withAnimation {
							avatar.color = color
						}
					} label: {
						Circle()
							.fill(color.color.gradient)
							.frame(width: 36, height: 36)
							.overlay {
								if isSelected {
									Image(systemName: "checkmark")
										.font(.subheadline.bold())
										.foregroundStyle(color.prefersDarkText ? Color(hex: 0x0B2540) : .white)
								}
							}
							.padding(3)
							.overlay {
								Circle()
									.strokeBorder(isSelected ? color.color : .clear, lineWidth: 2)
							}
					}
					.buttonStyle(.plain)
					.accessibilityLabel(color.title)
					.accessibilityAddTraits(isSelected ? .isSelected : [])
					.accessibilityIdentifier("avatarColor-\(color.rawValue)")
				}
			}
			.padding(.vertical, 4)
		} header: {
			Text("Hintergrundfarbe")
		}
	}

	private var ownImageSection: some View {
		Section {
			HStack(spacing: 12) {
				Image(systemName: "face.smiling")
					.foregroundStyle(Color.accentColor)
					.frame(width: 24)

				EmojiInputField { emoji in
					withAnimation {
						avatar.emoji = emoji
						avatar.imageData = nil
					}
				} onImage: { data in
					Task {
						await applyImage(data, inset: 0.08)
					}
				}
				.overlay(alignment: .leading) {
					Text("Emoji-Tastatur öffnen")
						.foregroundStyle(.tertiary)
						.allowsHitTesting(false)
				}
			}

			PhotosPicker(selection: $photoItem, matching: .images) {
				Label("Foto auswählen", systemImage: "photo.on.rectangle")
			}
			.accessibilityIdentifier("photoPickerButton")
		} header: {
			Text("Eigenes Bild")
		} footer: {
			Text("Über die Emoji-Tastatur kannst du jedes Emoji, deine Memoji-Sticker oder ein Genmoji (mit Apple Intelligence aus einer Beschreibung erzeugt) verwenden.")
		}
	}

	@ViewBuilder
	private var generateSection: some View {
		Section {
			if #available(iOS 18.1, *) {
				AvatarGeneratorRows(prompt: $generationPrompt, style: $generationStyle) {
					errorMessage = nil
					isShowingGenerator = true
				}
			} else {
				Text("Ab iOS 18.1 mit Apple Intelligence verfügbar.")
					.foregroundStyle(.secondary)
			}
		} header: {
			Text("Mit Text erzeugen")
		} footer: {
			Text("Wähle die Art und beschreibe den Avatar. Image Playground öffnet sich mit dieser Auswahl, das Ergebnis wird direkt als Avatar übernommen.")
		}
	}

	private func emojiButton(_ emoji: String) -> some View {
		let isSelected = avatar.imageData == nil && avatar.emoji == emoji

		return Button {
			withAnimation {
				avatar.emoji = emoji
				avatar.imageData = nil
			}
		} label: {
			Text(emoji)
				.font(.system(size: 30))
				.frame(width: 44, height: 44)
				.background(
					isSelected ? Color.accentColor.opacity(0.2) : Color.clear,
					in: RoundedRectangle(cornerRadius: 10)
				)
				.overlay {
					RoundedRectangle(cornerRadius: 10)
						.strokeBorder(isSelected ? Color.accentColor : .clear, lineWidth: 2)
				}
		}
		.buttonStyle(.plain)
		.accessibilityLabel(emoji)
		.accessibilityAddTraits(isSelected ? .isSelected : [])
		.accessibilityIdentifier("emoji-\(emoji)")
	}

	/// Shrinks the image off the main thread and uses it as the avatar.
	private func applyImage(_ data: Data?, inset: CGFloat = 0) async {
		guard let data else {
			errorMessage = "Das Bild konnte nicht übernommen werden."
			return
		}

		errorMessage = nil
		isProcessing = true
		let prepared = await Task.detached(priority: .userInitiated) {
			AvatarImage.prepare(data, inset: inset)
		}.value
		isProcessing = false

		guard let prepared else {
			errorMessage = "Das Bild konnte nicht übernommen werden."
			return
		}

		withAnimation {
			avatar.imageData = prepared
			avatar.emoji = nil
		}
	}
}

#Preview {
	@Previewable @State var avatar = AvatarStyle(emoji: "🦊", color: .orange)

	NavigationStack {
		AvatarPickerView(name: "Ben", avatar: $avatar)
	}
}
