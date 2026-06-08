
import ARKit
import CoreMedia
import Foundation
import Observation

@Observable
@MainActor
final class FaceTrackingViewModel: NSObject {

  var recordingState = RecordingState.idle
  var eyeLook = EyeLook()
  var analysisStatus = GazerSchemaV1.AnalysisStatus.pending
  var analysisFailureReason: RepresentationalSystemAnalysisError?
  var saveError: String?
  var savedJournalID: UUID?
  var isSceneActive = true
  var isAudioInterrupted = false
  var isAudioReadyForRecording = false
  var isFaceTrackingReadyForRecording = false
  var arSessionRestartRequestID = 0
  var arSessionReactivationRequestID = 0

  var isRecording: Bool {
    recordingState == .recording
  }

  var isFinishingRecording: Bool {
    recordingState == .finishing
  }

  var completedVideoURL: URL? {
    if case let .completed(url) = recordingState {
      return url
    }

    return nil
  }

  var recordingFailureReason: String? {
    if case let .failed(reason) = recordingState {
      return reason
    }

    return nil
  }

  var recordingInterruption: RecordingInterruption? {
    if case let .interrupted(reason, partialVideoURL) = recordingState {
      return RecordingInterruption(reason: reason, partialVideoURL: partialVideoURL)
    }

    return nil
  }

  var eyeCueSamples: [EyeCueSample] {
    recordingWorkflowCoordinator.eyeCueSamples
  }

  var recordingDuration: TimeInterval {
    recordingWorkflowCoordinator.recordingDuration
  }

  let speechRecognizer: any FaceTrackingSpeechRecording

  private let recordingWorkflowCoordinator: RecordingWorkflowCoordinator
  fileprivate nonisolated(unsafe) let frameWriter: RecordingFrameWriter
  fileprivate nonisolated(unsafe) let speechAudioBufferRouter: SpeechAudioBufferRouter

  convenience init(
    speechRecognizer: any FaceTrackingSpeechInput,
    movieWriter: any MovieWriting,
    journalSaver: (any JournalSaving)? = nil,
    videoThumbnailGenerator: any VideoThumbnailGenerating = VideoThumbnailGenerator()
  ) {
    self.init(
      configuration: FaceTrackingModuleFactory(
        speechRecognizer: speechRecognizer,
        movieWriter: movieWriter
      ).makeConfiguration(
        journalSaver: journalSaver,
        videoThumbnailGenerator: videoThumbnailGenerator
      )
    )
  }

  init(configuration: FaceTrackingViewModelConfiguration) {
    self.speechRecognizer = configuration.speechRecorder
    self.frameWriter = configuration.frameWriter
    self.speechAudioBufferRouter = configuration.speechAudioBufferRouter
    self.recordingWorkflowCoordinator = configuration.makeRecordingWorkflowCoordinator()
    super.init()
    let audioInterruptionRouter = configuration.makeAudioInterruptionRouter(
      onInterruptionBegan: { [weak self] _ in
        guard let self else {
          return
        }

        self.isAudioInterrupted = true
        self.isAudioReadyForRecording = false
        self.isFaceTrackingReadyForRecording = false
      },
      onInterruptionEnded: { [weak self] in
        Task { @MainActor in
          guard let self else {
            return
          }

          self.isAudioReadyForRecording = false
          self.isFaceTrackingReadyForRecording = false
          self.isAudioInterrupted = false
          if !self.isRecording {
            self.requestARSessionReactivation()
          }
          await self.recoverSpeechRecognitionAfterInterruption()
        }
      }
    )
    audioInterruptionRouter.start()
    self.audioInterruptionRouter = audioInterruptionRouter
  }

  @ObservationIgnored lazy var sessionRouter = FaceTrackingSessionRouter(
    onEyeLook: { [weak self] eyeLook in
      Task { @MainActor in
        self?.eyeLook = eyeLook
        self?.recordEyeCueSampleIfNeeded()
      }
    },
    onAudioSampleAvailability: { [weak self] in
      Task { @MainActor in
        self?.isAudioReadyForRecording = true
      }
    },
    onAudioSample: { [weak self, frameWriter, speechAudioBufferRouter] audioSampleBuffer, timestamp in
      guard frameWriter.isAcceptingFrames else {
        return
      }

      guard let timestamp,
            let recordingTimestamp = frameWriter.appendAudio(
              sampleBuffer: audioSampleBuffer,
              timestamp: timestamp
            ) else {
        return
      }

      Task { @MainActor in
        self?.updateRecordingDuration(to: recordingTimestamp)
      }

      speechAudioBufferRouter.route(
        audioSampleBuffer,
        recordingTimestamp: recordingTimestamp
      )
    },
    onVideoFrameAvailability: { [weak self] _ in
      Task { @MainActor in
        self?.isFaceTrackingReadyForRecording = true
      }
    },
    onVideoFrame: { [weak self, frameWriter] timestamp, capturedImage in
      guard let recordingTimestamp = frameWriter.appendVideo(
        timestamp: timestamp,
        capturedImage: capturedImage
      ) else {
        return
      }

      Task { @MainActor in
        self?.updateRecordingDuration(to: recordingTimestamp)
      }
    },
    onSessionInterrupted: { [frameWriter] in
      frameWriter.beginTimelineInterruption()
      Task { @MainActor [weak self] in
        guard let self else {
          return
        }

        self.isAudioReadyForRecording = false
        self.isFaceTrackingReadyForRecording = false
      }
    },
    onSessionInterruptionEnded: { [weak self] in
      Task { @MainActor in
        self?.isAudioReadyForRecording = false
        self?.isFaceTrackingReadyForRecording = false
        await self?.recoverSpeechRecognitionAfterInterruption()
      }
    },
    onSessionFailed: { [weak self] in
      Task { @MainActor in
        guard let self, self.isSceneActive else {
          return
        }

        self.isAudioReadyForRecording = false
        self.isFaceTrackingReadyForRecording = false
        self.interruptWriting(reason: .arSessionFailed)
      }
    }
  )

  nonisolated var sessionDelegateQueue: DispatchQueue {
    frameWriter.delegateQueue
  }

  func prepareSpeechRecognitionForRecording() async {
    await speechRecognizer.prepareForRecording()
  }

  func setSceneActive(_ isSceneActive: Bool) {
    self.isSceneActive = isSceneActive
  }

  func startWriting() {
    guard !isAudioInterrupted, isAudioReadyForRecording, isFaceTrackingReadyForRecording else {
      return
    }

    let result = recordingWorkflowCoordinator.startRecording(currentEyeLook: eyeLook)
    recordingState = result.recordingState

    guard result.didStartRecording else {
      return
    }

    analysisStatus = .pending
    analysisFailureReason = nil
    savedJournalID = nil
    saveError = nil
  }

  @discardableResult
  func persistJournalIfNeeded(videoURL: URL) async -> UUID? {
    let snapshot = RecordingJournalSnapshot(
      duration: recordingDuration,
      videoURL: videoURL,
      transcript: speechRecognizer.displayTranscription,
      eyeCueSamples: eyeCueSamples,
      speechCueSamples: speechRecognizer.speechCueSamples,
      analysisStatus: analysisStatus,
      analysisFailureReason: analysisFailureReason
    )

    do {
      let journalID = try await recordingWorkflowCoordinator.persistJournalIfNeeded(snapshot: snapshot)
      savedJournalID = journalID ?? savedJournalID
      return journalID
    } catch {
      saveError = error.localizedDescription
      return nil
    }
  }

  func finishWriting() {
    finishWriting(interruptionReason: nil)
  }

  func interruptWriting(reason: RecordingInterruptionReason) {
    finishWriting(interruptionReason: reason)
  }

  private func finishWriting(interruptionReason: RecordingInterruptionReason?) {
    guard recordingState == .recording else {
      return
    }

    recordingState = .finishing

    Task {
      let result = await recordingWorkflowCoordinator.finishRecording(
        interruptionReason: interruptionReason
      )
      if let analysisStatus = result.analysisStatus {
        self.analysisStatus = analysisStatus
      }
      analysisFailureReason = result.analysisFailureReason
      recordingState = result.recordingState
    }
  }

  func resetSessionState() {
    recordingState = .idle
    recordingWorkflowCoordinator.resetSession()
    analysisStatus = .pending
    analysisFailureReason = nil
  }

  @ObservationIgnored private var audioInterruptionRouter: AudioInterruptionRouter?

  private func requestARSessionRestart() {
    isAudioReadyForRecording = false
    isFaceTrackingReadyForRecording = false
    arSessionRestartRequestID += 1
  }

  private func requestARSessionReactivation() {
    isAudioReadyForRecording = false
    isFaceTrackingReadyForRecording = false
    arSessionReactivationRequestID += 1
  }

  private func updateRecordingDuration(to recordingTimestamp: TimeInterval) {
    recordingWorkflowCoordinator.updateRecordingDuration(to: recordingTimestamp)
  }

  private func recoverSpeechRecognitionAfterInterruption() async {
    await speechRecognizer.recoverRecordingTimelineAfterInterruption()
  }

  private func recordEyeCueSampleIfNeeded(force: Bool = false) {
    recordingWorkflowCoordinator.recordEyeCueSampleIfNeeded(
      currentEyeLook: eyeLook,
      recordingState: recordingState,
      force: force
    )
  }

}
