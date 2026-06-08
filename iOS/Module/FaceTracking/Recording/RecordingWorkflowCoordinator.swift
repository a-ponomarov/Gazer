
import Foundation

struct RecordingWorkflowStartResult {

  let recordingState: RecordingState
  let didStartRecording: Bool

}

@MainActor
final class RecordingWorkflowCoordinator {

  init(
    frameWriter: RecordingFrameWriter,
    speechRecognizer: any SpeechRecordingTimelineControlling & SpeechTranscriptionClearing,
    finalizationCoordinator: RecordingFinalizationCoordinator,
    journalPersister: RecordingJournalPersister,
    durationTracker: RecordingDurationTracker = RecordingDurationTracker(),
    eyeCueSampler: EyeCueSampler = EyeCueSampler()
  ) {
    self.frameWriter = frameWriter
    self.speechRecognizer = speechRecognizer
    self.finalizationCoordinator = finalizationCoordinator
    self.journalPersister = journalPersister
    self.durationTracker = durationTracker
    self.eyeCueSampler = eyeCueSampler
  }

  var eyeCueSamples: [EyeCueSample] {
    eyeCueSampler.samples
  }

  var recordingDuration: TimeInterval {
    durationTracker.duration
  }

  func startRecording(currentEyeLook: EyeLook) -> RecordingWorkflowStartResult {
    do {
      try frameWriter.start()
    } catch {
      return RecordingWorkflowStartResult(
        recordingState: .failed(error.localizedDescription),
        didStartRecording: false
      )
    }

    speechRecognizer.beginRecordingTimeline()
    eyeCueSampler.reset()
    durationTracker.start()
    journalPersister.reset()
    recordEyeCueSample(currentEyeLook: currentEyeLook, force: true)

    return RecordingWorkflowStartResult(
      recordingState: .recording,
      didStartRecording: true
    )
  }

  func finishRecording(
    interruptionReason: RecordingInterruptionReason?
  ) async -> RecordingFinalizationResult {
    await finalizationCoordinator.finish(interruptionReason: interruptionReason)
  }

  func updateRecordingDuration(to recordingTimestamp: TimeInterval) {
    durationTracker.updateDuration(to: recordingTimestamp)
  }

  @discardableResult
  func persistJournalIfNeeded(snapshot: RecordingJournalSnapshot) async throws -> UUID? {
    try await journalPersister.persistIfNeeded(snapshot: snapshot)
  }

  func resetSession() {
    durationTracker.reset()
    eyeCueSampler.reset()
    speechRecognizer.clearTranscription()
  }

  func recordEyeCueSampleIfNeeded(
    currentEyeLook: EyeLook,
    recordingState: RecordingState,
    force: Bool = false
  ) {
    guard recordingState == .recording else {
      return
    }

    recordEyeCueSample(currentEyeLook: currentEyeLook, force: force)
  }

  private let frameWriter: RecordingFrameWriter
  private let speechRecognizer: any SpeechRecordingTimelineControlling & SpeechTranscriptionClearing
  private let finalizationCoordinator: RecordingFinalizationCoordinator
  private let journalPersister: RecordingJournalPersister
  private let durationTracker: RecordingDurationTracker
  private var eyeCueSampler: EyeCueSampler

  private func recordEyeCueSample(currentEyeLook: EyeLook, force: Bool = false) {
    guard let elapsedTime = durationTracker.elapsedTime else {
      return
    }

    eyeCueSampler.recordSample(
      at: elapsedTime,
      direction: currentEyeLook.direction,
      force: force
    )
  }

}
