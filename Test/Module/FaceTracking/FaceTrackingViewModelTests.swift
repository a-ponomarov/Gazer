
import ARKit
import AVFoundation
import Foundation
import Testing
@testable import Gazer

@MainActor
struct FaceTrackingViewModelTests {

  @Test func startWritingMovesFromIdleToRecording() {
    let movieWriter = MovieWriterDouble()
    let speechRecognizer = SpeechRecognizerDouble()
    let viewModel = makeViewModel(
      movieWriter: movieWriter,
      speechRecognizer: speechRecognizer
    )

    viewModel.startWriting()

    #expect(viewModel.recordingState == .recording)
    #expect(viewModel.isRecording)
    #expect(movieWriter.didStart)
    #expect(speechRecognizer.didBeginRecordingTimeline)
    #expect(viewModel.analysisStatus == .pending)
    #expect(viewModel.analysisFailureReason == nil)
    #expect(viewModel.eyeCueSamples.count == 1)
  }

  @Test func failedStartMovesToFailedState() {
    let startError = RecordingTestError.startFailed
    let viewModel = makeViewModel(movieWriter: MovieWriterDouble(startError: startError))

    viewModel.startWriting()

    #expect(viewModel.recordingState == .failed(startError.localizedDescription))
    #expect(!viewModel.isRecording)
  }

  @Test func finishWritingMovesThroughFinishingToCompleted() async throws {
    let outputURL = URL(fileURLWithPath: "/tmp/completed.mov")
    let speechRecognizer = SpeechRecognizerDouble(
      transcription: "I see a river",
      speechCueSamples: [SpeechCueSample(text: "see", startTime: 0, duration: 1)]
    )
    let viewModel = makeViewModel(
      movieWriter: MovieWriterDouble(finishResult: .success(outputURL)),
      speechRecognizer: speechRecognizer
    )

    startRecording(on: viewModel)
    viewModel.finishWriting()

    #expect(viewModel.recordingState == .finishing)
    await waitForRecordingStateChange(on: viewModel)

    #expect(viewModel.recordingState == .completed(outputURL))
    #expect(speechRecognizer.didFinishRecordingTimeline)
    #expect(viewModel.analysisStatus == .pending)
  }

  @Test func failedFinishMovesToFailedState() async throws {
    let finishError = RecordingTestError.finishFailed
    let speechRecognizer = SpeechRecognizerDouble(transcription: "I hear it")
    let viewModel = makeViewModel(
      movieWriter: MovieWriterDouble(finishResult: .failure(finishError)),
      speechRecognizer: speechRecognizer
    )

    startRecording(on: viewModel)
    viewModel.finishWriting()
    await waitForRecordingStateChange(on: viewModel)

    #expect(viewModel.recordingState == .failed(finishError.localizedDescription))
    #expect(speechRecognizer.didFinishRecordingTimeline)
  }

  @Test func interruptedFinishKeepsPartialVideoURL() async throws {
    let partialURL = URL(fileURLWithPath: "/tmp/partial.mov")
    let viewModel = makeViewModel(
      movieWriter: MovieWriterDouble(finishResult: .success(partialURL)),
      speechRecognizer: SpeechRecognizerDouble(transcription: "Interrupted")
    )

    startRecording(on: viewModel)
    viewModel.interruptWriting(reason: .arSessionInterrupted)
    await waitForRecordingStateChange(on: viewModel)

    #expect(viewModel.recordingState == .interrupted(.arSessionInterrupted, partialVideoURL: partialURL))
  }

  @Test func persistJournalSavesRecordingSnapshot() async throws {
    let videoURL = URL(fileURLWithPath: "/tmp/persist.mov")
    let thumbnailData = Data([1, 2, 3])
    let speechCueSamples = [SpeechCueSample(text: "see", startTime: 0, duration: 1)]
    let speechRecognizer = SpeechRecognizerDouble(
      transcription: "I see it",
      speechCueSamples: speechCueSamples
    )
    let journalSaver = JournalSaverDouble()
    let thumbnailGenerator = VideoThumbnailGeneratorDouble(thumbnailData: thumbnailData)
    let viewModel = makeViewModel(
      speechRecognizer: speechRecognizer,
      journalSaver: journalSaver,
      videoThumbnailGenerator: thumbnailGenerator
    )

    startRecording(on: viewModel)
    speechRecognizer.transcription = "I see it"
    speechRecognizer.speechCueSamples = speechCueSamples

    let journalID = await viewModel.persistJournalIfNeeded(videoURL: videoURL)

    let request = try #require(journalSaver.saveRequests.first)
    #expect(journalID != nil)
    #expect(viewModel.savedJournalID == journalID)
    #expect(thumbnailGenerator.requestedURLs == [videoURL])
    #expect(request.videoURL == videoURL)
    #expect(request.transcript == "I see it")
    #expect(request.thumbnailData == thumbnailData)
    #expect(request.eyeCueSamples == viewModel.eyeCueSamples)
    #expect(request.speechCueSamples == speechCueSamples)
    #expect(request.analysisStatus == .pending)
    #expect(request.analysisFailureReason == nil)
  }

  @Test func persistJournalSkipsPreviouslySavedVideoURL() async throws {
    let videoURL = URL(fileURLWithPath: "/tmp/duplicate.mov")
    let journalSaver = JournalSaverDouble()
    let thumbnailGenerator = VideoThumbnailGeneratorDouble(thumbnailData: Data([9]))
    let viewModel = makeViewModel(
      journalSaver: journalSaver,
      videoThumbnailGenerator: thumbnailGenerator
    )

    startRecording(on: viewModel)
    _ = await viewModel.persistJournalIfNeeded(videoURL: videoURL)
    let secondJournalID = await viewModel.persistJournalIfNeeded(videoURL: videoURL)

    #expect(secondJournalID == nil)
    #expect(journalSaver.saveRequests.count == 1)
    #expect(thumbnailGenerator.requestedURLs == [videoURL])
  }

  @Test func builtInMicMutedAudioInterruptionDoesNotStopRecording() async throws {
    let viewModel = makeViewModel()

    startRecording(on: viewModel)
    NotificationCenter.default.post(
      name: AVAudioSession.interruptionNotification,
      object: AVAudioSession.sharedInstance(),
      userInfo: [
        AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.began.rawValue,
        AVAudioSessionInterruptionReasonKey: AVAudioSession.InterruptionReason.builtInMicMuted.rawValue
      ]
    )
    try? await Task.sleep(for: .milliseconds(20))

    #expect(viewModel.recordingState == .recording)
  }

  @Test func defaultAudioInterruptionDoesNotStopRecording() async throws {
    let viewModel = makeViewModel()

    startRecording(on: viewModel)
    NotificationCenter.default.post(
      name: AVAudioSession.interruptionNotification,
      object: AVAudioSession.sharedInstance(),
      userInfo: [
        AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.began.rawValue,
        AVAudioSessionInterruptionReasonKey: AVAudioSession.InterruptionReason.default.rawValue
      ]
    )
    try? await Task.sleep(for: .milliseconds(20))

    #expect(viewModel.recordingState == .recording)
  }

  @Test func routeDisconnectedAudioInterruptionDoesNotStopRecording() async throws {
    let viewModel = makeViewModel()

    startRecording(on: viewModel)
    NotificationCenter.default.post(
      name: AVAudioSession.interruptionNotification,
      object: AVAudioSession.sharedInstance(),
      userInfo: [
        AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.began.rawValue,
        AVAudioSessionInterruptionReasonKey: AVAudioSession.InterruptionReason.routeDisconnected.rawValue
      ]
    )
    try? await Task.sleep(for: .milliseconds(20))

    #expect(viewModel.recordingState == .recording)
  }

  @Test func inactiveSceneIgnoresAudioInterruptionNotification() async throws {
    let viewModel = makeViewModel()

    startRecording(on: viewModel)
    viewModel.setSceneActive(false)
    NotificationCenter.default.post(
      name: AVAudioSession.interruptionNotification,
      object: AVAudioSession.sharedInstance(),
      userInfo: [
        AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.began.rawValue,
        AVAudioSessionInterruptionReasonKey: AVAudioSession.InterruptionReason.routeDisconnected.rawValue
      ]
    )
    try? await Task.sleep(for: .milliseconds(20))

    #expect(viewModel.recordingState == .recording)
  }

  @Test func activeAudioInterruptionPreventsStartingRecording() async {
    let movieWriter = MovieWriterDouble()
    let viewModel = makeViewModel(movieWriter: movieWriter)

    NotificationCenter.default.post(
      name: AVAudioSession.interruptionNotification,
      object: AVAudioSession.sharedInstance(),
      userInfo: [
        AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.began.rawValue,
        AVAudioSessionInterruptionReasonKey: AVAudioSession.InterruptionReason.default.rawValue
      ]
    )
    await waitForAudioInterruption(on: viewModel)

    viewModel.startWriting()

    #expect(viewModel.isAudioInterrupted)
    #expect(viewModel.recordingState == .idle)
    #expect(!movieWriter.didStart)
  }

  @Test func endedAudioInterruptionWaitsForFaceTrackingBeforeStartingRecording() async {
    let movieWriter = MovieWriterDouble()
    let viewModel = makeViewModel(movieWriter: movieWriter)

    NotificationCenter.default.post(
      name: AVAudioSession.interruptionNotification,
      object: AVAudioSession.sharedInstance(),
      userInfo: [
        AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.began.rawValue,
        AVAudioSessionInterruptionReasonKey: AVAudioSession.InterruptionReason.default.rawValue
      ]
    )
    try? await Task.sleep(for: .milliseconds(20))
    NotificationCenter.default.post(
      name: AVAudioSession.interruptionNotification,
      object: AVAudioSession.sharedInstance(),
      userInfo: [
        AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.ended.rawValue
      ]
    )
    try? await Task.sleep(for: .milliseconds(20))

    viewModel.startWriting()

    #expect(!viewModel.isAudioInterrupted)
    #expect(!viewModel.isFaceTrackingReadyForRecording)
    #expect(viewModel.recordingState == .idle)
    #expect(!movieWriter.didStart)
  }

  @Test func faceAndAudioUpdatesAfterAudioInterruptionAllowStartingRecording() async {
    let movieWriter = MovieWriterDouble()
    let viewModel = makeViewModel(movieWriter: movieWriter)

    NotificationCenter.default.post(
      name: AVAudioSession.interruptionNotification,
      object: AVAudioSession.sharedInstance(),
      userInfo: [
        AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.began.rawValue,
        AVAudioSessionInterruptionReasonKey: AVAudioSession.InterruptionReason.default.rawValue
      ]
    )
    try? await Task.sleep(for: .milliseconds(20))
    NotificationCenter.default.post(
      name: AVAudioSession.interruptionNotification,
      object: AVAudioSession.sharedInstance(),
      userInfo: [
        AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.ended.rawValue
      ]
    )
    try? await Task.sleep(for: .milliseconds(20))
    viewModel.sessionRouter.sessionDidUpdateVideoFrameAvailability(timestamp: 1)
    viewModel.sessionRouter.sessionDidUpdateAudioSampleAvailability()
    try? await Task.sleep(for: .milliseconds(20))

    viewModel.startWriting()

    #expect(!viewModel.isAudioInterrupted)
    #expect(viewModel.isAudioReadyForRecording)
    #expect(viewModel.isFaceTrackingReadyForRecording)
    #expect(viewModel.recordingState == .recording)
    #expect(movieWriter.didStart)
  }

  @Test func faceTrackingUpdateAfterAudioInterruptionWaitsForAudioBeforeStartingRecording() async {
    let movieWriter = MovieWriterDouble()
    let viewModel = makeViewModel(movieWriter: movieWriter)

    NotificationCenter.default.post(
      name: AVAudioSession.interruptionNotification,
      object: AVAudioSession.sharedInstance(),
      userInfo: [
        AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.began.rawValue,
        AVAudioSessionInterruptionReasonKey: AVAudioSession.InterruptionReason.default.rawValue
      ]
    )
    try? await Task.sleep(for: .milliseconds(20))
    NotificationCenter.default.post(
      name: AVAudioSession.interruptionNotification,
      object: AVAudioSession.sharedInstance(),
      userInfo: [
        AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.ended.rawValue
      ]
    )
    try? await Task.sleep(for: .milliseconds(20))
    viewModel.sessionRouter.sessionDidUpdateVideoFrameAvailability(timestamp: 1)
    try? await Task.sleep(for: .milliseconds(20))

    viewModel.startWriting()

    #expect(!viewModel.isAudioReadyForRecording)
    #expect(viewModel.isFaceTrackingReadyForRecording)
    #expect(viewModel.recordingState == .idle)
    #expect(!movieWriter.didStart)
  }

  @Test func eyeLookUpdateAfterAudioInterruptionDoesNotAllowStartingRecording() async {
    let movieWriter = MovieWriterDouble()
    let viewModel = makeViewModel(movieWriter: movieWriter)

    NotificationCenter.default.post(
      name: AVAudioSession.interruptionNotification,
      object: AVAudioSession.sharedInstance(),
      userInfo: [
        AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.began.rawValue,
        AVAudioSessionInterruptionReasonKey: AVAudioSession.InterruptionReason.default.rawValue
      ]
    )
    try? await Task.sleep(for: .milliseconds(20))
    NotificationCenter.default.post(
      name: AVAudioSession.interruptionNotification,
      object: AVAudioSession.sharedInstance(),
      userInfo: [
        AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.ended.rawValue
      ]
    )
    try? await Task.sleep(for: .milliseconds(20))
    viewModel.sessionRouter.sessionDidUpdateEyeLook(EyeLook())
    try? await Task.sleep(for: .milliseconds(20))

    viewModel.startWriting()

    #expect(!viewModel.isFaceTrackingReadyForRecording)
    #expect(viewModel.recordingState == .idle)
    #expect(!movieWriter.didStart)
  }

  @Test func audioInterruptionEndedRecoversSpeechTimelineDuringRecording() async throws {
    let speechRecognizer = SpeechRecognizerDouble()
    let viewModel = makeViewModel(speechRecognizer: speechRecognizer)
    let initialReactivationRequestID = viewModel.arSessionReactivationRequestID

    startRecording(on: viewModel)
    NotificationCenter.default.post(
      name: AVAudioSession.interruptionNotification,
      object: AVAudioSession.sharedInstance(),
      userInfo: [
        AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.ended.rawValue
      ]
    )
    await waitForSpeechRecovery(on: speechRecognizer)

    #expect(viewModel.recordingState == .recording)
    #expect(viewModel.arSessionReactivationRequestID == initialReactivationRequestID)
    #expect(speechRecognizer.didRecoverRecordingTimelineAfterInterruption)
  }

  @Test func audioInterruptionEndedRecoversSpeechTimelineWhenIdle() async {
    let speechRecognizer = SpeechRecognizerDouble()
    let viewModel = makeViewModel(speechRecognizer: speechRecognizer)
    let initialReactivationRequestID = viewModel.arSessionReactivationRequestID

    NotificationCenter.default.post(
      name: AVAudioSession.interruptionNotification,
      object: AVAudioSession.sharedInstance(),
      userInfo: [
        AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.ended.rawValue
      ]
    )
    await waitForARSessionReactivation(on: viewModel, after: initialReactivationRequestID)
    await waitForSpeechRecovery(on: speechRecognizer)

    #expect(viewModel.recordingState == .idle)
    #expect(viewModel.arSessionReactivationRequestID > initialReactivationRequestID)
    #expect(!viewModel.isAudioReadyForRecording)
    #expect(!viewModel.isFaceTrackingReadyForRecording)
    #expect(speechRecognizer.didRecoverRecordingTimelineAfterInterruption)
  }

  @Test func arSessionInterruptionDoesNotStopRecording() async throws {
    let viewModel = makeViewModel()

    startRecording(on: viewModel)
    viewModel.sessionRouter.sessionWasInterrupted(ARSession())
    try? await Task.sleep(for: .milliseconds(20))

    #expect(viewModel.recordingState == .recording)
  }

  @Test func arSessionInterruptionEndedRecoversSpeechTimelineDuringRecording() async throws {
    let speechRecognizer = SpeechRecognizerDouble()
    let viewModel = makeViewModel(speechRecognizer: speechRecognizer)

    startRecording(on: viewModel)
    viewModel.sessionRouter.sessionInterruptionEnded(ARSession())
    try? await Task.sleep(for: .milliseconds(20))

    #expect(viewModel.recordingState == .recording)
    #expect(speechRecognizer.didRecoverRecordingTimelineAfterInterruption)
  }

  @Test func arSessionInterruptionEndedRecoversSpeechTimelineWhenIdle() async {
    let speechRecognizer = SpeechRecognizerDouble()
    let viewModel = makeViewModel(speechRecognizer: speechRecognizer)

    viewModel.sessionRouter.sessionInterruptionEnded(ARSession())
    try? await Task.sleep(for: .milliseconds(20))

    #expect(speechRecognizer.didRecoverRecordingTimelineAfterInterruption)
  }

  @Test func inactiveSceneIgnoresARSessionInterruption() async throws {
    let viewModel = makeViewModel()

    startRecording(on: viewModel)
    viewModel.setSceneActive(false)
    viewModel.sessionRouter.sessionWasInterrupted(ARSession())
    try? await Task.sleep(for: .milliseconds(20))

    #expect(viewModel.recordingState == .recording)
  }

  @Test func inactiveSceneIgnoresARSessionFailure() async throws {
    let viewModel = makeViewModel()

    startRecording(on: viewModel)
    viewModel.setSceneActive(false)
    viewModel.sessionRouter.session(ARSession(), didFailWithError: RecordingTestError.finishFailed)
    try? await Task.sleep(for: .milliseconds(20))

    #expect(viewModel.recordingState == .recording)
  }

  @Test func sceneWasBackgroundedInterruptionFinishesPartialRecording() async throws {
    let partialURL = URL(fileURLWithPath: "/tmp/background.mov")
    let viewModel = makeViewModel(
      movieWriter: MovieWriterDouble(finishResult: .success(partialURL)),
      speechRecognizer: SpeechRecognizerDouble(transcription: "Background")
    )

    startRecording(on: viewModel)
    viewModel.interruptWriting(reason: .sceneWasBackgrounded)
    await waitForTerminalRecordingState(on: viewModel)

    #expect(viewModel.recordingState == .interrupted(.sceneWasBackgrounded, partialVideoURL: partialURL))
  }

  @Test func sceneBecameInactiveInterruptionFinishesPartialRecording() async throws {
    let partialURL = URL(fileURLWithPath: "/tmp/inactive.mov")
    let viewModel = makeViewModel(
      movieWriter: MovieWriterDouble(finishResult: .success(partialURL)),
      speechRecognizer: SpeechRecognizerDouble(transcription: "Inactive")
    )

    startRecording(on: viewModel)
    viewModel.interruptWriting(reason: .sceneBecameInactive)
    await waitForTerminalRecordingState(on: viewModel)

    #expect(viewModel.recordingState == .interrupted(.sceneBecameInactive, partialVideoURL: partialURL))
  }

  private func makeViewModel(
    movieWriter: (any MovieWriting)? = nil,
    speechRecognizer: SpeechRecognizerDouble? = nil,
    journalSaver: (any JournalSaving)? = nil,
    videoThumbnailGenerator: any VideoThumbnailGenerating = VideoThumbnailGeneratorDouble(),
    isAudioReadyForRecording: Bool = true,
    isFaceTrackingReadyForRecording: Bool = true
  ) -> FaceTrackingViewModel {
    let viewModel = FaceTrackingViewModel(
      speechRecognizer: speechRecognizer ?? SpeechRecognizerDouble(),
      movieWriter: movieWriter ?? MovieWriterDouble(),
      journalSaver: journalSaver,
      videoThumbnailGenerator: videoThumbnailGenerator
    )
    viewModel.isAudioReadyForRecording = isAudioReadyForRecording
    viewModel.isFaceTrackingReadyForRecording = isFaceTrackingReadyForRecording
    return viewModel
  }

  private func startRecording(on viewModel: FaceTrackingViewModel) {
    viewModel.startWriting()
  }

  private func waitForAudioInterruption(on viewModel: FaceTrackingViewModel) async {
    for _ in 0..<50 where !viewModel.isAudioInterrupted {
      try? await Task.sleep(for: .milliseconds(10))
    }
  }

  private func waitForARSessionReactivation(
    on viewModel: FaceTrackingViewModel,
    after reactivationRequestID: Int
  ) async {
    for _ in 0..<50 where viewModel.arSessionReactivationRequestID <= reactivationRequestID {
      try? await Task.sleep(for: .milliseconds(10))
    }
  }

  private func waitForSpeechRecovery(on speechRecognizer: SpeechRecognizerDouble) async {
    for _ in 0..<50 where !speechRecognizer.didRecoverRecordingTimelineAfterInterruption {
      try? await Task.sleep(for: .milliseconds(10))
    }
  }

  private func waitForRecordingStateChange(on viewModel: FaceTrackingViewModel) async {
    for _ in 0..<50 where viewModel.recordingState == .finishing {
      try? await Task.sleep(for: .milliseconds(10))
    }
  }

  private func waitForTerminalRecordingState(on viewModel: FaceTrackingViewModel) async {
    for _ in 0..<50 {
      switch viewModel.recordingState {
      case .recording, .finishing:
        try? await Task.sleep(for: .milliseconds(10))
      case .idle, .completed, .interrupted, .failed:
        return
      }
    }
  }

}
