
import AVFoundation
import UIKit

protocol VideoThumbnailGenerating {

  func makeThumbnailData(for videoURL: URL) async -> Data?

}

struct VideoThumbnailGenerator: VideoThumbnailGenerating {

  func makeThumbnailData(for videoURL: URL) async -> Data? {
    guard FileManager.default.fileExists(atPath: videoURL.path) else {
      return nil
    }

    let asset = AVURLAsset(url: videoURL)

    do {
      let duration = try await asset.load(.duration)
      let midpoint = CMTimeMultiplyByFloat64(duration, multiplier: 0.5)
      let generator = AVAssetImageGenerator(asset: asset)
      generator.appliesPreferredTrackTransform = true
      generator.maximumSize = CGSize(width: 480, height: 0)

      let image = try await generator.image(at: midpoint).image
      return UIImage(cgImage: image).jpegData(compressionQuality: 0.78)
    } catch {
      return nil
    }
  }

}
