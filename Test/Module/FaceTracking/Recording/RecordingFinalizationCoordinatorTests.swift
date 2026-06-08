
import Foundation
import Testing
@testable import Gazer

@MainActor
struct RecordingFinalizationCoordinatorTests {

  @Test func successfulFinishReturnsCompletedStateAndPendingAnalysis() async {
    let outputURL = URL(fileURLWithPath: "/tmp/finalized.mov")
    let speechSamples = [SpeechCueSample(text: "see", startTime: 0, duration: 1)]
    let speechRecognizer = SpeechRecognizerDouble(
      transcription: "I see it",
      speechCueSamples: speechSamples
    )
    let coordinator = makeCoordinator(
      movieWriter: MovieWriterDouble(finishResult: .success(outputURL)),
      speechRecognizer: speechRecognizer
    )

    let result = await coordinator.finish(interruptionReason: nil)

    #expect(result.recordingState == .completed(outputURL))
    #expect(result.analysisStatus == .pending)
    #expect(result.analysisFailureReason == nil)
    #expect(speechRecognizer.didFinishRecordingTimeline)
    #expect(speechRecognizer.speechCueSamples == speechSamples)
  }

  @Test func failedFinishReturnsFailedStateAndSkipsAnalysis() async {
    let finishError = RecordingTestError.finishFailed
    let speechRecognizer = SpeechRecognizerDouble(transcription: "I hear it")
    let coordinator = makeCoordinator(
      movieWriter: MovieWriterDouble(finishResult: .failure(finishError)),
      speechRecognizer: speechRecognizer
    )

    let result = await coordinator.finish(interruptionReason: nil)

    #expect(result.recordingState == .failed(finishError.localizedDescription))
    #expect(result.analysisStatus == nil)
    #expect(result.analysisFailureReason == nil)
    #expect(speechRecognizer.didFinishRecordingTimeline)
  }

  @Test func interruptedFinishReturnsInterruptedStateWithPartialVideoURL() async {
    let partialURL = URL(fileURLWithPath: "/tmp/partial-finalized.mov")
    let coordinator = makeCoordinator(
      movieWriter: MovieWriterDouble(finishResult: .success(partialURL)),
      speechRecognizer: SpeechRecognizerDouble(transcription: "Interrupted")
    )

    let result = await coordinator.finish(interruptionReason: .arSessionInterrupted)

    #expect(result.recordingState == .interrupted(.arSessionInterrupted, partialVideoURL: partialURL))
  }

  private func makeCoordinator(
    movieWriter: MovieWriterDouble,
    speechRecognizer: SpeechRecognizerDouble? = nil
  ) -> RecordingFinalizationCoordinator {
    let speechRecognizer = speechRecognizer ?? SpeechRecognizerDouble()

    return RecordingFinalizationCoordinator(
      frameWriter: RecordingFrameWriter(movieWriter: movieWriter),
      speechRecognizer: speechRecognizer,
      durationTracker: RecordingDurationTracker()
    )
  }

}
