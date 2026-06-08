
import CoreMedia
import Foundation

protocol MovieWriting: AnyObject {

  nonisolated func append(sampleBuffer: CMSampleBuffer, timestamp: TimeInterval)
  nonisolated func append(timestamp: TimeInterval, capturedImage: CVPixelBuffer)
  nonisolated func start() throws
  nonisolated func finish(
    callbackQueue: DispatchQueue,
    completion: @escaping @Sendable (Result<URL, Error>) -> Void
  )
  nonisolated func cancel()

}
