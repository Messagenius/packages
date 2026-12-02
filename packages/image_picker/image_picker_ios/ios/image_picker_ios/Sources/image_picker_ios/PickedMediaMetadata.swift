// Copyright 2013 The Flutter Authors
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import AVFoundation
import ImageIO
import UIKit
import UniformTypeIdentifiers

/// Builds preselection results with the metadata and thumbnail of each saved file.
///
/// A value that can't be read is left nil without failing the result.
enum PickedMediaMetadata {
  /// Returns one result per item, in the given order.
  static func results(
    for items: [(path: String?, id: String?)], thumbnailMaxSize: Int64?
  ) async -> [PickedMediaResult] {
    await withTaskGroup(of: (Int, PickedMediaResult).self) { group in
      for (index, item) in items.enumerated() {
        group.addTask {
          (index, await result(path: item.path, id: item.id, thumbnailMaxSize: thumbnailMaxSize))
        }
      }
      var results = [PickedMediaResult?](repeating: nil, count: items.count)
      for await (index, result) in group {
        results[index] = result
      }
      return results.compactMap { $0 }
    }
  }

  static func result(path: String?, id: String?, thumbnailMaxSize: Int64?) async
    -> PickedMediaResult
  {
    guard let path else {
      return PickedMediaResult(path: nil, id: id)
    }
    let url = URL(fileURLWithPath: path)
    let type = UTType(filenameExtension: url.pathExtension.lowercased())
    let maxSize = thumbnailMaxSize.map { CGFloat($0) }
    let fileSize = (try? FileManager.default.attributesOfItem(atPath: path)[.size]) as? NSNumber

    var durationMs: Int64?
    var size: CGSize?
    var thumbnail: CGImage?
    if type?.conforms(to: .movie) == true {
      let asset = AVURLAsset(url: url)
      if let duration = try? await asset.load(.duration), duration.isNumeric {
        durationMs = Int64((duration.seconds * 1000).rounded())
      }
      size = await videoSize(of: asset)
      if let maxSize {
        thumbnail = await videoThumbnail(of: asset, maxSize: maxSize)
      }
    } else if let source = CGImageSourceCreateWithURL(url as CFURL, nil) {
      size = imageSize(of: source)
      if let maxSize {
        let longestSide = size.map { max($0.width, $0.height) } ?? maxSize
        thumbnail = imageThumbnail(of: source, maxSize: min(maxSize, longestSide))
      }
    }

    return PickedMediaResult(
      path: path,
      id: id,
      mimeType: type?.preferredMIMEType,
      durationMs: durationMs,
      width: size.map { Int64($0.width.rounded()) },
      height: size.map { Int64($0.height.rounded()) },
      fileSize: fileSize?.int64Value,
      thumbnailPath: thumbnail.flatMap(saveThumbnail))
  }

  /// The displayed size, with orientations 5–8 (rotated 90°) swapping width and height.
  private static func imageSize(of source: CGImageSource) -> CGSize? {
    guard let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
      let width = properties[kCGImagePropertyPixelWidth] as? Int,
      let height = properties[kCGImagePropertyPixelHeight] as? Int
    else {
      return nil
    }
    let orientation = properties[kCGImagePropertyOrientation] as? Int ?? 1
    return orientation >= 5
      ? CGSize(width: height, height: width) : CGSize(width: width, height: height)
  }

  private static func videoSize(of asset: AVURLAsset) async -> CGSize? {
    guard let track = (try? await asset.loadTracks(withMediaType: .video))?.first,
      let loaded = try? await track.load(.naturalSize, .preferredTransform)
    else {
      return nil
    }
    let rect = CGRect(origin: .zero, size: loaded.0).applying(loaded.1)
    return CGSize(width: abs(rect.width), height: abs(rect.height))
  }

  private static func imageThumbnail(of source: CGImageSource, maxSize: CGFloat) -> CGImage? {
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceThumbnailMaxPixelSize: maxSize,
      kCGImageSourceCreateThumbnailWithTransform: true,
    ]
    return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
  }

  private static func videoThumbnail(of asset: AVURLAsset, maxSize: CGFloat) async -> CGImage? {
    let generator = AVAssetImageGenerator(asset: asset)
    generator.appliesPreferredTrackTransform = true
    generator.maximumSize = CGSize(width: maxSize, height: maxSize)
    let image = await withCheckedContinuation { continuation in
      generator.generateCGImagesAsynchronously(forTimes: [NSValue(time: .zero)]) {
        _, image, _, _, _ in
        continuation.resume(returning: image)
      }
    }
    // Releasing the generator cancels its pending request.
    withExtendedLifetime(generator) {}
    return image
  }

  private static func saveThumbnail(_ image: CGImage) -> String? {
    guard let data = UIImage(cgImage: image).jpegData(compressionQuality: 0.8) else {
      return nil
    }
    return ImagePickerPhotoAssetUtil.createFile(
      data, atPath: ImagePickerPhotoAssetUtil.temporaryFilePath("_thumbnail.jpg"))
  }
}
