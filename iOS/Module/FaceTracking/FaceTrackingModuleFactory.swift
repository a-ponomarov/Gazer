
import Foundation

@MainActor
struct FaceTrackingModuleFactory {

  init(
    speechRecognizer: any FaceTrackingSpeechInput,
    movieWriter: any MovieWriting
  ) {
    self.speechRecognizer = speechRecognizer
    self.movieWriter = movieWriter
  }

  func makeViewModel(
    journalSaver: (any JournalSaving)? = nil,
    videoThumbnailGenerator: any VideoThumbnailGenerating = VideoThumbnailGenerator()
  ) -> FaceTrackingViewModel {
    FaceTrackingViewModel(
      configuration: makeConfiguration(
        journalSaver: journalSaver,
        videoThumbnailGenerator: videoThumbnailGenerator
      )
    )
  }

  func makeConfiguration(
    journalSaver: (any JournalSaving)? = nil,
    videoThumbnailGenerator: any VideoThumbnailGenerating = VideoThumbnailGenerator()
  ) -> FaceTrackingViewModelConfiguration {
    let frameWriter = RecordingFrameWriter(movieWriter: movieWriter)
    let speechAudioBufferRouter = SpeechAudioBufferRouter(audioBufferAcceptor: speechRecognizer)
    let journalPersister = RecordingJournalPersister(
      journalSaver: journalSaver,
      videoThumbnailGenerator: videoThumbnailGenerator
    )

    return FaceTrackingViewModelConfiguration(
      speechRecorder: speechRecognizer,
      frameWriter: frameWriter,
      speechAudioBufferRouter: speechAudioBufferRouter,
      recordingWorkflowFactory: {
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
          journalPersister: journalPersister,
          durationTracker: durationTracker
        )
      }
    )
  }

  private let speechRecognizer: any FaceTrackingSpeechInput
  private let movieWriter: any MovieWriting

}
