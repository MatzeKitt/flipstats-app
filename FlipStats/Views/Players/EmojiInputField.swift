import SwiftUI
import UIKit

/// A text field that opens the emoji keyboard and accepts emojis, Memoji stickers and Genmoji.
///
/// Memoji and Genmoji arrive as image glyphs (iOS 18+) and are passed on as image data;
/// plain emojis as text. The field clears itself after every input.
struct EmojiInputField: UIViewRepresentable {
	let onEmoji: (String) -> Void
	let onImage: (Data) -> Void

	func makeUIView(context: Context) -> EmojiTextView {
		let textView = EmojiTextView()
		textView.font = .preferredFont(forTextStyle: .title2)
		textView.adjustsFontForContentSizeCategory = true
		textView.isScrollEnabled = false
		textView.backgroundColor = .clear
		textView.textContainerInset = UIEdgeInsets(top: 6, left: 0, bottom: 6, right: 0)
		textView.textContainer.lineFragmentPadding = 0
		textView.returnKeyType = .done
		textView.autocorrectionType = .no
		textView.delegate = context.coordinator
		textView.accessibilityIdentifier = "emojiInputField"
		textView.accessibilityLabel = "Emoji, Memoji oder Genmoji eingeben"

		if #available(iOS 18.0, *) {
			textView.supportsAdaptiveImageGlyph = true
		}

		return textView
	}

	func updateUIView(_ uiView: EmojiTextView, context: Context) {
		context.coordinator.parent = self
	}

	func sizeThatFits(_ proposal: ProposedViewSize, uiView: EmojiTextView, context: Context) -> CGSize? {
		CGSize(width: proposal.width ?? 200, height: 44)
	}

	func makeCoordinator() -> Coordinator {
		Coordinator(parent: self)
	}

	final class Coordinator: NSObject, UITextViewDelegate {
		var parent: EmojiInputField

		init(parent: EmojiInputField) {
			self.parent = parent
		}

		func textView(_ textView: UITextView, shouldChangeTextIn range: NSRange, replacementText text: String) -> Bool {
			if text == "\n" {
				textView.resignFirstResponder()
				return false
			}

			return true
		}

		func textViewDidChange(_ textView: UITextView) {
			defer {
				textView.text = ""
			}

			if #available(iOS 18.0, *), let glyph = firstImageGlyph(in: textView.attributedText) {
				parent.onImage(glyph.imageContent)
				textView.resignFirstResponder()
				return
			}

			if let emoji = textView.text.first(where: \.isEmoji) {
				parent.onEmoji(String(emoji))
				textView.resignFirstResponder()
			}
		}

		@available(iOS 18.0, *)
		private func firstImageGlyph(in text: NSAttributedString) -> NSAdaptiveImageGlyph? {
			var result: NSAdaptiveImageGlyph?

			text.enumerateAttribute(.adaptiveImageGlyph, in: NSRange(location: 0, length: text.length)) { value, _, stop in
				if let glyph = value as? NSAdaptiveImageGlyph {
					result = glyph
					stop.pointee = true
				}
			}

			return result
		}
	}
}

/// Prefers the emoji keyboard when it is enabled on the device.
final class EmojiTextView: UITextView {
	override var textInputMode: UITextInputMode? {
		UITextInputMode.activeInputModes.first { $0.primaryLanguage == "emoji" } ?? super.textInputMode
	}
}
