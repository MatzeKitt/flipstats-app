import ImageIO
import UIKit

/// Turns photos, stickers and generated images into small square avatar images.
enum AvatarImage {
	/// Edge length of stored avatars in pixels.
	static let pixelSize = 400

	/// Downsamples the image, crops it to a centered square and encodes it.
	///
	/// Images with transparency (Memoji, Genmoji, generated images) stay PNG so the background
	/// color shows through; `inset` adds a transparent margin around them. Photos become JPEG.
	static func prepare(_ data: Data, inset: CGFloat = 0) -> Data? {
		guard
			let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary),
			CGImageSourceGetCount(source) > 0
		else {
			return nil
		}

		let options: [CFString: Any] = [
			kCGImageSourceCreateThumbnailFromImageAlways: true,
			kCGImageSourceCreateThumbnailWithTransform: true,
			kCGImageSourceThumbnailMaxPixelSize: pixelSize * 3,
		]

		guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, largestImageIndex(in: source), options as CFDictionary) else {
			return nil
		}

		let hasAlpha = ![.none, .noneSkipFirst, .noneSkipLast].contains(cgImage.alphaInfo)
		let width = CGFloat(cgImage.width)
		let height = CGFloat(cgImage.height)
		let side = min(width, height)
		let output = min(CGFloat(pixelSize), side)
		let insetFactor = hasAlpha ? min(max(inset, 0), 0.4) : 0

		let format = UIGraphicsImageRendererFormat()
		format.scale = 1
		format.opaque = !hasAlpha

		let image = UIGraphicsImageRenderer(size: CGSize(width: output, height: output), format: format).image { _ in
			let scale = output * (1 - 2 * insetFactor) / side
			let size = CGSize(width: width * scale, height: height * scale)
			UIImage(cgImage: cgImage).draw(in: CGRect(
				x: (output - size.width) / 2,
				y: (output - size.height) / 2,
				width: size.width,
				height: size.height
			))
		}

		return hasAlpha ? image.pngData() : image.jpegData(compressionQuality: 0.8)
	}

	/// Sticker images (adaptive image glyphs) contain several sizes; use the largest one.
	private static func largestImageIndex(in source: CGImageSource) -> Int {
		(0..<CGImageSourceGetCount(source)).max { lhs, rhs in
			pixelWidth(in: source, at: lhs) < pixelWidth(in: source, at: rhs)
		} ?? 0
	}

	private static func pixelWidth(in source: CGImageSource, at index: Int) -> Int {
		let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any]
		return properties?[kCGImagePropertyPixelWidth] as? Int ?? 0
	}
}

/// Decoded avatar images, so lists don't decode the same image on every render.
@MainActor
enum AvatarImageCache {
	private static let cache = NSCache<NSData, UIImage>()

	/// Decodes images ahead of time, so they appear without a delay when scrolling to them.
	static func preload(_ images: [Data]) async {
		for data in images where cache.object(forKey: data as NSData) == nil {
			guard !Task.isCancelled else {
				return
			}

			if let image = await UIImage(data: data)?.byPreparingForDisplay() {
				cache.setObject(image, forKey: data as NSData)
			}
		}
	}

	static func image(for data: Data) -> UIImage? {
		let key = data as NSData

		if let cached = cache.object(forKey: key) {
			return cached
		}

		guard let image = UIImage(data: data) else {
			return nil
		}

		cache.setObject(image, forKey: key)
		return image
	}
}
