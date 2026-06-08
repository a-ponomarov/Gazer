
import CoreMedia
import Foundation
import os

nonisolated final class RecordingFrameWriter {

  nonisolated let delegateQueue: DispatchQueue

  init(
    movieWriter: any MovieWriting,
    delegateQueue: DispatchQueue = DispatchQueue(
      label: "au.gazer.ARSessionDelegate",
      qos: .userInitiated
    )
  ) {
    self.movieWriter = movieWriter
    self.delegateQueue = delegateQueue
  }

  var isAcceptingFrames: Bool {
    acceptingFramesState.withLock { $0 }
  }

  func start() throws {
    try delegateQueue.sync {
      try movieWriter.start()
      timestampNormalizer.reset()
      setIsAcceptingFrames(true)
    }
  }

  func stopAcceptingFrames() {
    setIsAcceptingFrames(false)
  }

  func beginTimelineInterruption() {
    timestampNormalizer.beginInterruption()
  }

  func finish() async throws -> URL {
    let sendableSelf = UnsafeSendable(self)
    return try await withCheckedThrowingContinuation { continuation in
      delegateQueue.async { [sendableSelf] in
        let frameWriter = sendableSelf.value
        frameWriter.movieWriter.finish(callbackQueue: frameWriter.delegateQueue) { result in
          continuation.resume(with: result)
        }
      }
    }
  }

  func cancel() {
    let sendableSelf = UnsafeSendable(self)
    delegateQueue.async { [sendableSelf] in
      sendableSelf.value.movieWriter.cancel()
    }
  }

  @discardableResult
  func appendAudio(sampleBuffer: CMSampleBuffer, timestamp: TimeInterval) -> TimeInterval? {
    guard isAcceptingFrames else {
      return nil
    }

    let recordingTimestamp = timestampNormalizer.recordingTimestamp(
      for: timestamp,
      isVideoFrame: false
    )
    movieWriter.append(sampleBuffer: sampleBuffer, timestamp: recordingTimestamp)
    return recordingTimestamp
  }

  @discardableResult
  func appendVideo(timestamp: TimeInterval, capturedImage: CVPixelBuffer) -> TimeInterval? {
    guard isAcceptingFrames else {
      return nil
    }

    let recordingTimestamp = timestampNormalizer.recordingTimestamp(
      for: timestamp,
      isVideoFrame: true
    )
    movieWriter.append(timestamp: recordingTimestamp, capturedImage: capturedImage)
    return recordingTimestamp
  }

  private let movieWriter: any MovieWriting
  private let timestampNormalizer = RecordingTimestampNormalizer()
  private let acceptingFramesState = OSAllocatedUnfairLock(initialState: false)

  private func setIsAcceptingFrames(_ isAcceptingFrames: Bool) {
    acceptingFramesState.withLock { state in
      state = isAcceptingFrames
    }
  }

}

nonisolated private final class RecordingTimestampNormalizer: @unchecked Sendable {

  func reset() {
    lock.withLock {
      state = State()
    }
  }

  func beginInterruption() {
    lock.withLock {
      state.interruptionSourceTimestamp = state.lastSourceTimestamp
    }
  }

  func recordingTimestamp(
    for sourceTimestamp: TimeInterval,
    isVideoFrame: Bool
  ) -> TimeInterval {
    lock.withLock {
      if state.sourceStartTimestamp == nil {
        state.sourceStartTimestamp = sourceTimestamp
      }

      let didResumeAfterInterruption: Bool
      if let interruptionSourceTimestamp = state.interruptionSourceTimestamp {
        let expectedResumeTimestamp = interruptionSourceTimestamp + state.lastVideoFrameDuration
        state.sourceOffset += max(0, sourceTimestamp - expectedResumeTimestamp)
        state.interruptionSourceTimestamp = nil
        didResumeAfterInterruption = true
      } else {
        didResumeAfterInterruption = false
      }

      let sourceStartTimestamp = state.sourceStartTimestamp ?? sourceTimestamp
      let recordingTimestamp = max(0, sourceTimestamp - sourceStartTimestamp - state.sourceOffset)

      if isVideoFrame,
         !didResumeAfterInterruption,
         let lastVideoSourceTimestamp = state.lastVideoSourceTimestamp,
         sourceTimestamp > lastVideoSourceTimestamp {
        state.lastVideoFrameDuration = sourceTimestamp - lastVideoSourceTimestamp
      }

      state.lastSourceTimestamp = sourceTimestamp
      if isVideoFrame {
        state.lastVideoSourceTimestamp = sourceTimestamp
      }

      return recordingTimestamp
    }
  }

  private struct State {
    var sourceStartTimestamp: TimeInterval?
    var sourceOffset: TimeInterval = 0
    var lastSourceTimestamp: TimeInterval?
    var lastVideoSourceTimestamp: TimeInterval?
    var lastVideoFrameDuration: TimeInterval = 1.0 / 60.0
    var interruptionSourceTimestamp: TimeInterval?
  }

  private let lock = OSAllocatedUnfairLock(initialState: ())
  private var state = State()

}
