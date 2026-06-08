
import ARKit
import AVFoundation
import CoreImage
import Foundation
import OSLog

nonisolated final class MovieWriter: MovieWriting {

  func append(sampleBuffer: CMSampleBuffer, timestamp: TimeInterval) {
    var timingInfoCount: CMItemCount = 0
    CMSampleBufferGetSampleTimingInfoArray(
      sampleBuffer,
      entryCount: 0,
      arrayToFill: nil,
      entriesNeededOut: &timingInfoCount
    )

    var timingInfo = Array(repeating: CMSampleTimingInfo(), count: timingInfoCount)
    CMSampleBufferGetSampleTimingInfoArray(
      sampleBuffer,
      entryCount: timingInfoCount,
      arrayToFill: &timingInfo,
      entriesNeededOut: &timingInfoCount
    )

    guard let audioTime = relativePresentationTime(for: timestamp) else {
      return
    }

    for index in 0..<timingInfoCount {
      timingInfo[index].decodeTimeStamp = audioTime
      timingInfo[index].presentationTimeStamp = audioTime
    }

    var audioBuffer: CMSampleBuffer?

    CMSampleBufferCreateCopyWithNewTiming(
      allocator: kCFAllocatorDefault,
      sampleBuffer: sampleBuffer,
      sampleTimingEntryCount: timingInfoCount,
      sampleTimingArray: &timingInfo,
      sampleBufferOut: &audioBuffer
    )

    if audioInput?.isReadyForMoreMediaData ?? false, let audioBuffer {
      let didAppend = audioInput?.append(audioBuffer) ?? false
      if !didAppend {
        AppLog.recording.warning("Failed to append audio sample: \(String(describing: self.assetWriter?.error), privacy: .public)")
      }
    }
  }

  func append(timestamp: TimeInterval, capturedImage: CVPixelBuffer) {
    guard let videoInput, let pixelBufferAdaptor else {
      return
    }

    guard videoInput.isReadyForMoreMediaData,
          let squarePixelBuffer = makeSquarePixelBuffer(from: capturedImage, using: pixelBufferAdaptor) else {
      return
    }

    let presentationTime = videoPresentationTime(for: timestamp)
    let didAppend = pixelBufferAdaptor.append(squarePixelBuffer, withPresentationTime: presentationTime)
    if !didAppend {
      AppLog.recording.warning("Failed to append video frame: \(String(describing: self.assetWriter?.error), privacy: .public)")
    } else {
      hasAppendedVideoFrame = true
    }
  }

  func start() throws {
    do {
      try setup()

      guard let assetWriter else {
        throw Error.missingAssetWriter
      }

      guard assetWriter.startWriting() else {
        throw assetWriter.error ?? Error.startFailed
      }

      assetWriter.startSession(atSourceTime: .zero)
    } catch {
      reset(deleteOutputFile: true)
      throw error
    }
  }

  func finish(
    callbackQueue: DispatchQueue,
    completion: @escaping @Sendable (Result<URL, Swift.Error>) -> Void
  ) {
    guard let assetWriter else {
      completion(.failure(Error.finalizationFailed))
      return
    }

    guard hasAppendedVideoFrame else {
      assetWriter.cancelWriting()
      reset(deleteOutputFile: true)
      completion(.failure(Error.missingVideoFrames))
      return
    }

    audioInput?.markAsFinished()
    videoInput?.markAsFinished()

    let sendableSelf = UnsafeSendable(self)
    let sendableAssetWriter = UnsafeSendable(assetWriter)
    assetWriter.finishWriting { [sendableSelf, sendableAssetWriter] in
      callbackQueue.async { [sendableSelf, sendableAssetWriter] in
        let movieWriter = sendableSelf.value
        let assetWriter = sendableAssetWriter.value
        let writerStatus = assetWriter.status
        let writerError = assetWriter.error
        let url = movieWriter.outputURL

        guard writerStatus == .completed else {
          AppLog.recording.error("Failed to finish recording: \(String(describing: writerError), privacy: .public)")
          movieWriter.reset(deleteOutputFile: true)
          completion(.failure(writerError ?? Error.finalizationFailed))
          return
        }

        guard let url else {
          movieWriter.reset(deleteOutputFile: true)
          completion(.failure(Error.missingOutputURL))
          return
        }

        movieWriter.reset(deleteOutputFile: false)
        completion(.success(url))
      }
    }
  }

  func cancel() {
    assetWriter?.cancelWriting()
    reset(deleteOutputFile: true)
  }

  enum Error: LocalizedError {
    case missingAssetWriter
    case missingOutputURL
    case unsupportedAudioInput
    case unsupportedVideoInput
    case startFailed
    case finalizationFailed
    case missingVideoFrames

    var errorDescription: String? {
      switch self {
      case .missingAssetWriter:
        String.movieWriterNotPreparedMessage
      case .missingOutputURL:
        String.recordingOutputFileMissingMessage
      case .unsupportedAudioInput:
        String.movieWriterCannotAddAudioInputMessage
      case .unsupportedVideoInput:
        String.movieWriterCannotAddVideoInputMessage
      case .startFailed:
        String.movieWriterStartFailedMessage
      case .finalizationFailed:
        String.movieWriterFinalizationFailedMessage
      case .missingVideoFrames:
        String.movieWriterMissingVideoFramesMessage
      }
    }
  }

  private var outputURL: URL?
  private var pixelBufferAdaptor: AVAssetWriterInputPixelBufferAdaptor?
  private var assetWriter: AVAssetWriter?
  private var audioInput: AVAssetWriterInput?
  private var videoInput: AVAssetWriterInput?
  private var startTime: CMTime?
  private var hasAppendedVideoFrame = false

  private let ciContext = CIContext()
  private static let squareVideoLength = 1080
  private static let videoExtension = ".mov"

  private func reset(deleteOutputFile: Bool) {
    let url = outputURL
    audioInput = nil
    videoInput = nil
    pixelBufferAdaptor = nil
    assetWriter = nil
    outputURL = nil
    startTime = nil
    hasAppendedVideoFrame = false

    if deleteOutputFile, let url {
      do {
        try FileManager.default.removeItem(at: url)
      } catch {
        AppLog.recording.warning("Failed to remove incomplete recording: \(error.localizedDescription, privacy: .public)")
      }
    }
  }

  private func relativePresentationTime(for timestamp: TimeInterval) -> CMTime? {
    guard let startTime else {
      return nil
    }

    let currentTime = timestamp.cmTime
    let relativeTime = currentTime - startTime
    return CMTimeCompare(relativeTime, .zero) < 0 ? .zero : relativeTime
  }

  private func videoPresentationTime(for timestamp: TimeInterval) -> CMTime {
    let currentTime = timestamp.cmTime

    if let startTime {
      return currentTime - startTime
    }

    startTime = currentTime
    return .zero
  }

  private func setup() throws {
    let outputURL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
      .appendingPathComponent(UUID().uuidString + Self.videoExtension)
    self.outputURL = outputURL

    let assetWriter = try AVAssetWriter(outputURL: outputURL, fileType: .mov)
    self.assetWriter = assetWriter

    let audioInput = AVAssetWriterInput(mediaType: .audio, outputSettings: nil)
    audioInput.expectsMediaDataInRealTime = true

    let videoInput = AVAssetWriterInput(mediaType: .video, outputSettings: [
      AVVideoCodecKey: AVVideoCodecType.h264,
      AVVideoWidthKey: Self.squareVideoLength,
      AVVideoHeightKey: Self.squareVideoLength
    ])
    videoInput.expectsMediaDataInRealTime = true
    videoInput.transform = CGAffineTransform(rotationAngle: CGFloat.pi / 2)

    let pixelBufferAdaptor = AVAssetWriterInputPixelBufferAdaptor(
      assetWriterInput: videoInput,
      sourcePixelBufferAttributes: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
        kCVPixelBufferWidthKey as String: Self.squareVideoLength,
        kCVPixelBufferHeightKey as String: Self.squareVideoLength,
        kCVPixelBufferCGImageCompatibilityKey as String: true,
        kCVPixelBufferCGBitmapContextCompatibilityKey as String: true,
        kCVPixelBufferIOSurfacePropertiesKey as String: [:]
      ]
    )

    guard assetWriter.canAdd(audioInput) else {
      throw Error.unsupportedAudioInput
    }

    guard assetWriter.canAdd(videoInput) else {
      throw Error.unsupportedVideoInput
    }

    self.audioInput = audioInput
    self.videoInput = videoInput
    self.pixelBufferAdaptor = pixelBufferAdaptor

    assetWriter.add(audioInput)
    assetWriter.add(videoInput)
  }

  private func makeSquarePixelBuffer(
    from capturedImage: CVPixelBuffer,
    using pixelBufferAdaptor: AVAssetWriterInputPixelBufferAdaptor
  ) -> CVPixelBuffer? {
    guard let pixelBufferPool = pixelBufferAdaptor.pixelBufferPool else {
      return nil
    }

    var outputPixelBuffer: CVPixelBuffer?
    let creationStatus = CVPixelBufferPoolCreatePixelBuffer(
      kCFAllocatorDefault,
      pixelBufferPool,
      &outputPixelBuffer
    )

    guard creationStatus == kCVReturnSuccess, let outputPixelBuffer else {
      return nil
    }

    let sourceImage = CIImage(cvPixelBuffer: capturedImage)
    let sourceExtent = sourceImage.extent
    let cropLength = min(sourceExtent.width, sourceExtent.height)
    let cropRect = CGRect(
      x: sourceExtent.midX - cropLength / 2,
      y: sourceExtent.midY - cropLength / 2,
      width: cropLength,
      height: cropLength
    )
    let scale = CGFloat(Self.squareVideoLength) / cropLength
    let squareImage = sourceImage
      .cropped(to: cropRect)
      .transformed(by: CGAffineTransform(translationX: -cropRect.minX, y: -cropRect.minY))
      .transformed(by: CGAffineTransform(scaleX: scale, y: scale))

    ciContext.render(
      squareImage,
      to: outputPixelBuffer,
      bounds: CGRect(x: 0, y: 0, width: Self.squareVideoLength, height: Self.squareVideoLength),
      colorSpace: CGColorSpaceCreateDeviceRGB()
    )

    return outputPixelBuffer
  }

}

private extension TimeInterval {

  nonisolated var cmTime: CMTime {
    CMTime(value: CMTimeValue(self * Double(NSEC_PER_SEC)), timescale: CMTimeScale(NSEC_PER_SEC))
  }

}
