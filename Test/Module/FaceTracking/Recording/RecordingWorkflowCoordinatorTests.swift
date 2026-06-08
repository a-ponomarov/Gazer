
import Foundation
import Testing
@testable import Gazer

@MainActor
struct RecordingWorkflowCoordinatorTests {

  @Test func startRecordingStartsWriterTimelineDurationAndEyeSampling() {
    let movieWriter = MovieWriterDouble()
    let speechRecognizer = SpeechRecognizerDouble()
    let coordinator = makeCoordinator(
      movieWriter: movieWriter,
      speechRecognizer: speechRecognizer
    )

    let result = coordinator.startRecording(currentEyeLook: EyeLook(direction: .upRight))

    #expect(result.recordingState == .recording)
    #expect(result.didStartRecording)
    #expect(movieWriter.didStart)
    #expect(speechRecognizer.didBeginRecordingTimeline)
    #expect(coordinator.recordingDuration >= 0)
    #expect(coordinator.eyeCueSamples.count == 1)
    #expect(coordinator.eyeCueSamples.first?.direction == .upRight)
  }

  @Test func failedStartReturnsFailedStateWithoutStartingTimeline() {
    let startError = RecordingTestError.startFailed
    let speechRecognizer = SpeechRecognizerDouble()
    let coordinator = makeCoordinator(
      movieWriter: MovieWriterDouble(startError: startError),
      speechRecognizer: speechRecognizer
    )

    let result = coordinator.startRecording(currentEyeLook: EyeLook())

    #expect(result.recordingState == .failed(startError.localizedDescription))
    #expect(!result.didStartRecording)
    #expect(!speechRecognizer.didBeginRecordingTimeline)
    #expect(coordinator.eyeCueSamples.isEmpty)
  }

  @Test func finishRecordingDelegatesToFinalizationCoordinator() async {
    let outputURL = URL(fileURLWithPath: "/tmp/workflow-finished.mov")
    let speechRecognizer = SpeechRecognizerDouble(transcription: "I see it")
    let coordinator = makeCoordinator(
      movieWriter: MovieWriterDouble(finishResult: .success(outputURL)),
      speechRecognizer: speechRecognizer
    )

    _ = coordinator.startRecording(currentEyeLook: EyeLook())
    let result = await coordinator.finishRecording(interruptionReason: nil)

    #expect(result.recordingState == .completed(outputURL))
    #expect(speechRecognizer.didFinishRecordingTimeline)
  }

  @Test func resetSessionClearsDurationSamplesAndTranscription() {
    let speechRecognizer = SpeechRecognizerDouble(transcription: "Before reset")
    let coordinator = makeCoordinator(speechRecognizer: speechRecognizer)

    _ = coordinator.startRecording(currentEyeLook: EyeLook(direction: .downLeft))
    coordinator.updateRecordingDuration(to: 3)
    coordinator.resetSession()

    #expect(coordinator.recordingDuration == 0)
    #expect(coordinator.eyeCueSamples.isEmpty)
    #expect(speechRecognizer.didClearTranscription)
    #expect(speechRecognizer.displayTranscription.isEmpty)
  }

  @Test func updateRecordingDurationUsesRecordingTimelineTime() {
    let coordinator = makeCoordinator()

    _ = coordinator.startRecording(currentEyeLook: EyeLook())
    coordinator.updateRecordingDuration(to: 1.5)
    coordinator.updateRecordingDuration(to: 1.0)

    #expect(coordinator.recordingDuration == 1.5)
  }

  private func makeCoordinator(
    movieWriter: MovieWriterDouble? = nil,
    speechRecognizer: SpeechRecognizerDouble? = nil,
    journalSaver: (any JournalSaving)? = nil
  ) -> RecordingWorkflowCoordinator {
    let movieWriter = movieWriter ?? MovieWriterDouble()
    let speechRecognizer = speechRecognizer ?? SpeechRecognizerDouble()
    let frameWriter = RecordingFrameWriter(movieWriter: movieWriter)
    let durationTracker = RecordingDurationTracker()
    let finalizationCoordinator = RecordingFinalizationCoordinator(
      frameWriter: frameWriter,
      speechRecognizer: speechRecognizer,
      durationTracker: durationTracker
    )

    return RecordingWorkflowCoordinator(
      frameWriter: frameWriter,
      speechRecognizer: speechRecognizer,
      finalizationCoordinator: finalizationCoordinator,
      journalPersister: RecordingJournalPersister(
        journalSaver: journalSaver,
        videoThumbnailGenerator: VideoThumbnailGeneratorDouble()
      ),
      durationTracker: durationTracker
    )
  }

}
