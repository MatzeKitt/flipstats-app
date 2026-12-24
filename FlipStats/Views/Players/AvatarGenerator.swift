import ImagePlayground
import SwiftUI

/// The kind of image Image Playground creates for an avatar.
enum AvatarGenerationStyle: String, CaseIterable, Identifiable {
	case emoji
	case animation
	case illustration
	case sketch

	var id: Self { self }

	var title: String {
		switch self {
		case .emoji: "Genmoji"
		case .animation: "Animation"
		case .illustration: "Illustration"
		case .sketch: "Skizze"
		}
	}

	var systemImage: String {
		switch self {
		case .emoji: "face.smiling"
		case .animation: "sparkles"
		case .illustration: "paintbrush.pointed"
		case .sketch: "pencil.and.scribble"
		}
	}

	var placeholder: String {
		switch self {
		case .emoji: "z. B. „Fuchs mit Krone“"
		default: "z. B. „Astronaut mit Spielkarten“"
		}
	}

	@available(iOS 18.4, *)
	var playgroundStyle: ImagePlaygroundStyle {
		switch self {
		case .emoji: .emoji
		case .animation: .animation
		case .illustration: .illustration
		case .sketch: .sketch
		}
	}
}

/// Description, style and generate button. The sheet itself is attached to the whole screen.
@available(iOS 18.1, *)
struct AvatarGeneratorRows: View {
	@Binding var prompt: String
	@Binding var style: AvatarGenerationStyle
	let onGenerate: () -> Void

	@Environment(\.supportsImagePlayground) private var supportsImagePlayground
	@FocusState private var isPromptFocused: Bool

	var body: some View {
		if supportsImagePlayground {
			if #available(iOS 18.4, *) {
				HStack(spacing: 8) {
					ForEach(AvatarGenerationStyle.allCases) { option in
						styleButton(option)
					}
				}
				.padding(.vertical, 4)
			}

			TextField(style.placeholder, text: $prompt)
				.focused($isPromptFocused)
				.submitLabel(.go)
				.onSubmit(start)
				.accessibilityIdentifier("generationPromptField")

			Button(action: start) {
				Label(style == .emoji ? "Genmoji erzeugen" : "Bild erzeugen", systemImage: "wand.and.stars")
			}
			.accessibilityIdentifier("generateAvatarButton")
		} else {
			Text("Benötigt ein Gerät mit aktivierter Apple Intelligence.")
				.foregroundStyle(.secondary)
		}
	}

	private func styleButton(_ option: AvatarGenerationStyle) -> some View {
		let isSelected = option == style

		return Button {
			style = option
		} label: {
			VStack(spacing: 6) {
				Image(systemName: option.systemImage)
					.font(.title3)
					.frame(height: 24)
				Text(option.title)
					.font(.caption2.weight(.medium))
					.lineLimit(1)
					.minimumScaleFactor(0.8)
			}
			.frame(maxWidth: .infinity)
			.padding(.vertical, 10)
			.foregroundStyle(isSelected ? Color.accentColor : Color.primary)
			.background(
				isSelected ? Color.accentColor.opacity(0.15) : Color(.tertiarySystemFill),
				in: RoundedRectangle(cornerRadius: 12)
			)
			.overlay {
				RoundedRectangle(cornerRadius: 12)
					.strokeBorder(isSelected ? Color.accentColor : .clear, lineWidth: 2)
			}
		}
		.buttonStyle(.plain)
		.accessibilityAddTraits(isSelected ? .isSelected : [])
		.accessibilityIdentifier("generationStyle-\(option.rawValue)")
	}

	private func start() {
		isPromptFocused = false
		onGenerate()
	}
}

/// Presents Image Playground with the chosen style and hands back the result.
///
/// Genmoji come back as image glyphs, all other styles as an image file. The result is held
/// back until the sheet is closed: changing the screen behind an open Image Playground sheet
/// makes it reload and briefly show an empty state.
struct AvatarGeneratorSheet: ViewModifier {
	@Binding var isPresented: Bool
	let prompt: String
	let style: AvatarGenerationStyle
	/// Image data (or `nil` if it could not be read) and whether it is a Genmoji.
	let onResult: (Data?, Bool) -> Void

	/// A reference type, so storing values does not re-render the screen.
	@State private var storage = Storage()

	func body(content: Content) -> some View {
		presenting(content)
			.onChange(of: isPresented) { _, isPresented in
				if !isPresented {
					deliverPendingResult()
				}
			}
	}

	@ViewBuilder
	private func presenting(_ content: Content) -> some View {
		if #available(iOS 27.0, *) {
			sheet(on: content)
				.imagePlaygroundGenerationStyle(style.playgroundStyle)
		} else if #available(iOS 18.1, *) {
			controllerSheet(on: content)
		} else {
			content
		}
	}

	@available(iOS 27.0, *)
	private func sheet(on content: Content) -> some View {
		content.imagePlaygroundSheet(
			isPresented: $isPresented,
			concepts: concepts
		) { url in
			// The file is temporary: read it before the handler returns.
			receive(Self.readData(at: url), isGlyph: false)
		} onAdaptiveImageGlyphCreation: { glyph in
			receive(glyph.imageContent, isGlyph: true)
		} onCancellation: {
			storage.pendingResult = nil
		}
	}

	/// Before iOS 27, SwiftUI's sheet can't hand back a Genmoji, but its view controller can.
	@available(iOS 18.1, *)
	private func controllerSheet(on content: Content) -> some View {
		content.sheet(isPresented: $isPresented) {
			ImagePlaygroundController(concepts: concepts, style: style) { result in
				switch result {
				case let .image(url):
					// The file is temporary: read it before the handler returns.
					receive(Self.readData(at: url), isGlyph: false)
				case let .glyph(glyph):
					receive(glyph.imageContent, isGlyph: true)
				case .cancelled:
					storage.pendingResult = nil
				}
				isPresented = false
			}
			.ignoresSafeArea()
		}
	}

	/// The same array instance as long as the prompt is unchanged, so re-renders don't count
	/// as a new configuration for the open sheet.
	@available(iOS 18.1, *)
	private var concepts: [ImagePlaygroundConcept] {
		if storage.conceptsPrompt == prompt, let cached = storage.concepts as? [ImagePlaygroundConcept] {
			return cached
		}

		let text = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
		let concepts: [ImagePlaygroundConcept] = text.isEmpty ? [] : [.text(text)]
		storage.conceptsPrompt = prompt
		storage.concepts = concepts
		return concepts
	}

	private func receive(_ data: Data?, isGlyph: Bool) {
		storage.pendingResult = PendingResult(data: data, isGlyph: isGlyph)

		if !isPresented {
			deliverPendingResult()
		}
	}

	private func deliverPendingResult() {
		guard let result = storage.pendingResult else {
			return
		}

		storage.pendingResult = nil
		Task { @MainActor in
			onResult(result.data, result.isGlyph)
		}
	}

	private static func readData(at url: URL) -> Data? {
		let isScoped = url.startAccessingSecurityScopedResource()

		defer {
			if isScoped {
				url.stopAccessingSecurityScopedResource()
			}
		}

		return try? Data(contentsOf: url)
	}

	private struct PendingResult {
		let data: Data?
		let isGlyph: Bool
	}

	private final class Storage {
		var pendingResult: PendingResult?
		var conceptsPrompt: String?
		/// `[ImagePlaygroundConcept]`, typed loosely because the type needs iOS 18.1.
		var concepts: Any?
	}
}

/// Image Playground's view controller, configured once and never changed while it is open.
@available(iOS 18.1, *)
private struct ImagePlaygroundController: UIViewControllerRepresentable {
	enum Result {
		case image(URL)
		case glyph(NSAdaptiveImageGlyph)
		case cancelled
	}

	let concepts: [ImagePlaygroundConcept]
	let style: AvatarGenerationStyle
	let onFinish: (Result) -> Void

	func makeUIViewController(context: Context) -> ImagePlaygroundViewController {
		let controller = ImagePlaygroundViewController()
		controller.concepts = concepts
		controller.delegate = context.coordinator
		if #available(iOS 18.4, *) {
			controller.selectedGenerationStyle = style.playgroundStyle
		}
		return controller
	}

	func updateUIViewController(_ controller: ImagePlaygroundViewController, context: Context) {}

	func makeCoordinator() -> Coordinator {
		Coordinator(onFinish: onFinish)
	}

	final class Coordinator: NSObject, ImagePlaygroundViewController.Delegate {
		private let onFinish: (Result) -> Void

		init(onFinish: @escaping (Result) -> Void) {
			self.onFinish = onFinish
		}

		func imagePlaygroundViewController(_ controller: ImagePlaygroundViewController, didCreateImageAt imageURL: URL) {
			onFinish(.image(imageURL))
		}

		func imagePlaygroundViewController(_ controller: ImagePlaygroundViewController, didCreate adaptiveImageGlyph: NSAdaptiveImageGlyph) {
			onFinish(.glyph(adaptiveImageGlyph))
		}

		func imagePlaygroundViewControllerDidCancel(_ controller: ImagePlaygroundViewController) {
			onFinish(.cancelled)
		}
	}
}
