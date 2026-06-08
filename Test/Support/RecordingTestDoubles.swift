
import AVFoundation
import CoreMedia
import Foundation
@testable import Gazer

enum RecordingTestError: LocalizedError, Equatable {
  case startFailed
  case finishFailed

  var errorDescription: String? {
    switch self {
    case .startFailed:
      "Start failed"
    case .finishFailed:
      "Finish failed"
    }
  }
}

final class VideoThumbnailGeneratorDouble: VideoThumbnailGenerating {

  let thumbnailData: Data?
  private(set) var requestedURLs: [URL] = []

  init(thumbnailData: Data? = nil) {
    self.thumbnailData = thumbnailData
  }

  func makeThumbnailData(for videoURL: URL) async -> Data? {
    requestedURLs.append(videoURL)
    return thumbnailData
  }

}

nonisolated final class MovieWriterDouble: MovieWriting {

  let startError: (any Error)?
  let finishResult: Result<URL, any Error>

  private let lock = NSLock()
  private var _didCancel = false
  private var _didStart = false
  private var _audioTimestamps: [TimeInterval] = []
  private var _videoTimestamps: [TimeInterval] = []

  init(
    startError: (any Error)? = nil,
    finishResult: Result<URL, any Error> = .success(URL(fileURLWithPath: "/tmp/recording.mov"))
  ) {
    self.startError = startError
    self.finishResult = finishResult
  }

  var didStart: Bool {
    lock.withLock { _didStart }
  }

  var didCancel: Bool {
    lock.withLock { _didCancel }
  }

  var audioTimestamps: [TimeInterval] {
    lock.withLock { _audioTimestamps }
  }

  var videoTimestamps: [TimeInterval] {
    lock.withLock { _videoTimestamps }
  }

  func append(sampleBuffer: CMSampleBuffer, timestamp: TimeInterval) {
    lock.withLock {
      _audioTimestamps.append(timestamp)
    }
  }

  func append(timestamp: TimeInterval, capturedImage: CVPixelBuffer) {
    lock.withLock {
      _videoTimestamps.append(timestamp)
    }
  }

  func start() throws {
    if let startError {
      throw startError
    }

    lock.withLock {
      _didStart = true
    }
  }

  func finish(
    callbackQueue: DispatchQueue,
    completion: @escaping @Sendable (Result<URL, any Error>) -> Void
  ) {
    let finishResult = finishResult
    callbackQueue.async {
      completion(finishResult)
    }
  }

  func cancel() {
    lock.withLock {
      _didCancel = true
    }
  }

}
