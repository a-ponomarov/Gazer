
import Foundation
import Testing
@testable import Gazer

@MainActor
struct FaceTrackingViewModelConfigurationTests {

  @Test func injectedFactoriesAreUsedToBuildWorkflowAndAudioRouter() {
    let speechRecognizer = SpeechRecognizerDouble()
    let frameWriter = RecordingFrameWriter(movieWriter: MovieWriterDouble())
    let speechAudioBufferRouter = SpeechAudioBufferRouter(audioBufferAcceptor: speechRecognizer)
    var didBuildRecordingWorkflow = false
    var didBuildAudioInterruptionRouter = false
    let configuration = FaceTrackingViewModelConfiguration(
      speechRecorder: speechRecognizer,
      frameWriter: frameWriter,
      speechAudioBufferRouter: speechAudioBufferRouter,
      recordingWorkflowFactory: {
        didBuildRecordingWorkflow = true
        return makeWorkflowCoordinator(
          frameWriter: frameWriter,
          speechRecognizer: speechRecognizer
        )
      },
      audioInterruptionRouterFactory: { onInterruptionBegan, onInterruptionEnded in
        didBuildAudioInterruptionRouter = true
        return AudioInterruptionRouter(
          onInterruptionBegan: onInterruptionBegan,
          onInterruptionEnded: onInterruptionEnded
        )
      }
    )

    _ = configuration.makeRecordingWorkflowCoordinator()
    _ = configuration.makeAudioInterruptionRouter(
      onInterruptionBegan: { _ in },
      onInterruptionEnded: {}
    )

    #expect(didBuildRecordingWorkflow)
    #expect(didBuildAudioInterruptionRouter)
  }

  private func makeWorkflowCoordinator(
    frameWriter: RecordingFrameWriter,
    speechRecognizer: SpeechRecognizerDouble
  ) -> RecordingWorkflowCoordinator {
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
        journalSaver: nil,
        videoThumbnailGenerator: VideoThumbnailGeneratorDouble()
      ),
      durationTracker: durationTracker
    )
  }

}
