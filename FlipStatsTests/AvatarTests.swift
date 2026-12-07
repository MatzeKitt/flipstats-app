import SwiftData
import Testing
import UIKit
@testable import FlipStats

struct AvatarImageTests {
	private func makeImage(width: Int, height: Int, opaque: Bool) -> Data {
		let format = UIGraphicsImageRendererFormat()
		format.scale = 1
		format.opaque = opaque

		let image = UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format).image { context in
			UIColor.systemTeal.setFill()
			let rect = opaque
				? CGRect(x: 0, y: 0, width: width, height: height)
				: CGRect(x: width / 4, y: height / 4, width: width / 2, height: height / 2)
			context.fill(rect)
		}

		return opaque ? image.jpegData(compressionQuality: 0.9)! : image.pngData()!
	}

	@Test func photoBecomesSquareJPEG() throws {
		let data = try #require(AvatarImage.prepare(makeImage(width: 1800, height: 1200, opaque: true)))
		let image = try #require(UIImage(data: data))

		#expect(data.starts(with: [0xFF, 0xD8]))
		#expect(image.size == CGSize(width: AvatarImage.pixelSize, height: AvatarImage.pixelSize))
	}

	@Test func smallImageIsNotUpscaled() throws {
		let data = try #require(AvatarImage.prepare(makeImage(width: 120, height: 300, opaque: true)))
		let image = try #require(UIImage(data: data))

		#expect(image.size == CGSize(width: 120, height: 120))
	}

	@Test func transparentImageStaysPNGWithTransparentCorners() throws {
		let data = try #require(AvatarImage.prepare(makeImage(width: 600, height: 600, opaque: false), inset: 0.1))
		let image = try #require(UIImage(data: data)?.cgImage)

		#expect(data.starts(with: [0x89, 0x50, 0x4E, 0x47]))
		#expect(image.width == AvatarImage.pixelSize)
		#expect(alpha(of: image, x: 2, y: 2) == 0)
		#expect(alpha(of: image, x: image.width / 2, y: image.height / 2) == 255)
	}

	@Test func rejectsNonImageData() {
		#expect(AvatarImage.prepare(Data("kein Bild".utf8)) == nil)
		#expect(AvatarImage.prepare(Data()) == nil)
	}

	private func alpha(of image: CGImage, x: Int, y: Int) -> UInt8 {
		var pixel = [UInt8](repeating: 0, count: 4)
		let context = CGContext(
			data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
			space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
		)!
		context.draw(image, in: CGRect(x: -x, y: -(image.height - 1 - y), width: image.width, height: image.height))
		return pixel[3]
	}
}

struct EmojiTests {
	@Test(arguments: ["😀", "🦊", "⚡️", "🇩🇪", "👨‍👩‍👧", "1️⃣", "👍🏽"])
	func detectsEmoji(_ text: String) {
		#expect(Character(text).isEmoji)
	}

	@Test(arguments: ["a", "1", "#", "©", " ", "ß"])
	func ignoresTextCharacters(_ text: String) {
		#expect(!Character(text).isEmoji)
	}

	@Test func catalogContainsOnlySingleEmojis() {
		for emoji in EmojiCatalog.all {
			#expect(emoji.count == 1, "\(emoji)")
			#expect(emoji.first?.isEmoji == true, "\(emoji)")
		}

		#expect(Set(EmojiCatalog.all).count == EmojiCatalog.all.count)
	}
}

@MainActor
struct PlayerAvatarStyleTests {
	@Test func defaultColorIsStableAndReadable() {
		#expect(AvatarColor.defaultColor(for: "Anna") == AvatarColor.defaultColor(for: "anna"))
		#expect(AvatarColor.namePalette.allSatisfy { !$0.prefersDarkText })
		#expect(AvatarColor.namePalette.contains(AvatarColor.defaultColor(for: "Clara")))
	}

	@Test func storesAvatarOnPlayer() throws {
		let container = try ModelContainer(
			for: Player.self, Game.self, GameParticipant.self,
			configurations: ModelConfiguration(isStoredInMemoryOnly: true)
		)
		let player = Player(name: "Ben")
		container.mainContext.insert(player)

		#expect(player.avatar == AvatarStyle())
		#expect(!player.avatar.isCustom)

		player.avatar = AvatarStyle(emoji: "🦊", color: .yellow)
		#expect(player.avatarEmoji == "🦊")
		#expect(player.avatarColor == "yellow")
		#expect(player.avatar.isCustom)

		let imageData = Data([1, 2, 3])
		player.avatar = AvatarStyle(imageData: imageData)
		#expect(player.avatar == AvatarStyle(imageData: imageData))
		#expect(player.avatarEmoji == nil)
	}

	@Test func participantUsesPlayerAvatar() throws {
		let container = try ModelContainer(
			for: Player.self, Game.self, GameParticipant.self,
			configurations: ModelConfiguration(isStoredInMemoryOnly: true)
		)
		let player = Player(name: "Ben")
		container.mainContext.insert(player)
		player.avatar = AvatarStyle(emoji: "🎩")

		let game = Game.create(players: [player], in: container.mainContext)
		#expect(game.orderedParticipants.first?.player?.avatar.emoji == "🎩")
		#expect(PlayerStatistics(player: player).avatar.emoji == "🎩")
	}
}
