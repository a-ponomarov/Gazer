
import Foundation

struct RecordingFinalizationResult {

  let recordingState: RecordingState
  let analysisStatus: GazerSchemaV1.AnalysisStatus?
  let analysisFailureReason: RepresentationalSystemAnalysisError?

}

@MainActor
final class RecordingFinalizationCoordinator {

  init(
    frameWriter: RecordingFrameWriter,
    speechRecognizer: any SpeechRecordingTimelineControlling,
    durationTracker: RecordingDurationTracker,
    backgroundTask: RecordingFinalizationBackgroundTask = RecordingFinalizationBackgroundTask()
  ) {
    self.frameWriter = frameWriter
    self.speechRecognizer = speechRecognizer
    self.durationTracker = durationTracker
    self.backgroundTask = backgroundTask
  }

  func finish(interruptionReason: RecordingInterruptionReason?) async -> RecordingFinalizationResult {
    frameWriter.stopAcceptingFrames()
    beginBackgroundTaskIfNeeded()

    defer { endBackgroundTaskIfNeeded() }

    durationTracker.stop()

    let url: URL
    do {
      url = try await frameWriter.finish()
    } catch {
      await speechRecognizer.finishRecordingTimeline()
      return RecordingFinalizationResult(
        recordingState: failedRecordingState(error: error, interruptionReason: interruptionReason),
        analysisStatus: nil,
        analysisFailureReason: nil
      )
    }

    await speechRecognizer.finishRecordingTimeline()

    return RecordingFinalizationResult(
      recordingState: completedRecordingState(url: url, interruptionReason: interruptionReason),
      analysisStatus: .pending,
      analysisFailureReason: nil
    )
  }

  private let frameWriter: RecordingFrameWriter
  private let speechRecognizer: any SpeechRecordingTimelineControlling
  private let durationTracker: RecordingDurationTracker
  private let backgroundTask: RecordingFinalizationBackgroundTask

  private func beginBackgroundTaskIfNeeded() {
    backgroundTask.begin { [weak self] in
      self?.cancelFinalizationAfterBackgroundTimeExpired()
    }
  }

  private func endBackgroundTaskIfNeeded() {
    backgroundTask.end()
  }

  private func cancelFinalizationAfterBackgroundTimeExpired() {
    guard backgroundTask.isActive else {
      return
    }

    frameWriter.stopAcceptingFrames()
    frameWriter.cancel()
    backgroundTask.end()
  }

  private func failedRecordingState(
    error: any Error,
    interruptionReason: RecordingInterruptionReason?
  ) -> RecordingState {
    if let interruptionReason {
      return .interrupted(interruptionReason, partialVideoURL: nil)
    }

    return .failed(error.localizedDescription)
  }

  private func completedRecordingState(
    url: URL,
    interruptionReason: RecordingInterruptionReason?
  ) -> RecordingState {
    if let interruptionReason {
      return .interrupted(interruptionReason, partialVideoURL: url)
    }

    return .completed(url)
  }

}
