
import Foundation

typealias FaceTrackingSpeechRecording = SpeechRecognitionPreparing
  & SpeechRecordingTimelineControlling
  & SpeechTranscriptionClearing
  & SpeechRecognitionAvailabilityProviding

typealias FaceTrackingSpeechInput = FaceTrackingSpeechRecording
  & SpeechAudioBufferAccepting

@MainActor
struct FaceTrackingViewModelConfiguration {

  let speechRecorder: any FaceTrackingSpeechRecording
  let frameWriter: RecordingFrameWriter
  let speechAudioBufferRouter: SpeechAudioBufferRouter

  init(
    speechRecorder: any FaceTrackingSpeechRecording,
    frameWriter: RecordingFrameWriter,
    speechAudioBufferRouter: SpeechAudioBufferRouter,
    recordingWorkflowFactory: @escaping () -> RecordingWorkflowCoordinator,
    audioInterruptionRouterFactory: @escaping (
      @escaping (RecordingInterruptionReason) -> Void,
      @escaping () -> Void
    ) -> AudioInterruptionRouter = { onInterruptionBegan, onInterruptionEnded in
      AudioInterruptionRouter(
        onInterruptionBegan: onInterruptionBegan,
        onInterruptionEnded: onInterruptionEnded
      )
    }
  ) {
    self.speechRecorder = speechRecorder
    self.frameWriter = frameWriter
    self.speechAudioBufferRouter = speechAudioBufferRouter
    self.recordingWorkflowFactory = recordingWorkflowFactory
    self.audioInterruptionRouterFactory = audioInterruptionRouterFactory
  }

  func makeRecordingWorkflowCoordinator() -> RecordingWorkflowCoordinator {
    recordingWorkflowFactory()
  }

  func makeAudioInterruptionRouter(
    onInterruptionBegan: @escaping (RecordingInterruptionReason) -> Void,
    onInterruptionEnded: @escaping () -> Void
  ) -> AudioInterruptionRouter {
    audioInterruptionRouterFactory(onInterruptionBegan, onInterruptionEnded)
  }

  private let recordingWorkflowFactory: () -> RecordingWorkflowCoordinator
  private let audioInterruptionRouterFactory: (
    @escaping (RecordingInterruptionReason) -> Void,
    @escaping () -> Void
  ) -> AudioInterruptionRouter

}
