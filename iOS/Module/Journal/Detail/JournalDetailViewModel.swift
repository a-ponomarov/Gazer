
import AVKit
import Foundation
import Observation

@MainActor
@Observable
final class JournalDetailViewModel {

  let journal: GazerSchemaV1.Journal

  private(set) var isRetryingAnalysis = false
  var deleteOutcome: JournalDeletionOutcome?
  var analysisRetryError: String?

  init(
    journal: GazerSchemaV1.Journal,
    representationalSystemAnalyzer: any RepresentationalSystemAnalyzing,
    makeJournalPersistence: @escaping @MainActor () -> any JournalAnalysisUpdating & JournalDeleting
  ) {
    self.journal = journal
    self.playbackCoordinator = JournalPlaybackCoordinator(journal: journal)
    self.analysisRetryCoordinator = JournalAnalysisRetryCoordinator(
      representationalSystemAnalyzer: representationalSystemAnalyzer,
      makeAnalysisUpdater: makeJournalPersistence
    )
    self.deletionCoordinator = JournalDeletionCoordinator(
      makeJournalDeleter: makeJournalPersistence
    )
  }

  var player: AVPlayer? {
    playbackCoordinator.player
  }

  var eyeCueSamples: [EyeCueSample] {
    playbackCoordinator.eyeCueSamples
  }

  var speechCueSamples: [SpeechCueSample] {
    playbackCoordinator.speechCueSamples
  }

  var playbackEyeCueSample: EyeCueSample? {
    playbackCoordinator.playbackEyeCueSample
  }

  var playbackEyeLook: EyeLook {
    playbackCoordinator.playbackEyeLook
  }

  var playbackSpeechCueSample: SpeechCueSample? {
    playbackCoordinator.playbackSpeechCueSample
  }

  var playbackSpeechCueSampleIndex: Int? {
    playbackCoordinator.playbackSpeechCueSampleIndex
  }

  var currentPlaybackTime: TimeInterval {
    get {
      playbackCoordinator.currentPlaybackTime
    }
    set {
      playbackCoordinator.currentPlaybackTime = newValue
    }
  }

  var videoDuration: TimeInterval {
    playbackCoordinator.videoDuration
  }

  var isVideoPresent: Bool {
    playbackCoordinator.isVideoPresent
  }

  var videoURL: URL {
    journal.videoURL
  }

  var playbackSliderUpperBound: TimeInterval {
    playbackCoordinator.playbackSliderUpperBound
  }

  var hasPlaybackMetrics: Bool {
    playbackCoordinator.hasPlaybackMetrics
  }

  func loadTimelineSamples() {
    playbackCoordinator.loadTimelineSamples()
  }

  func loadPlayerIfNeeded() {
    playbackCoordinator.loadPlayerIfNeeded()
  }

  func loadVideoDuration() async {
    await playbackCoordinator.loadVideoDuration()
  }

  func syncPlaybackMetrics() async {
    await playbackCoordinator.syncPlaybackMetrics()
  }

  func pausePlayback() {
    playbackCoordinator.pausePlayback()
  }

  func beginSliderEditing() {
    playbackCoordinator.beginSliderEditing()
  }

  func endSliderEditing() {
    playbackCoordinator.endSliderEditing()
  }

  func seek(to timeInterval: TimeInterval) {
    playbackCoordinator.seek(to: timeInterval)
  }

  func eyeCueSample(forSpeechCueSampleAt index: Int) -> EyeCueSample? {
    playbackCoordinator.eyeCueSample(forSpeechCueSampleAt: index)
  }

  func analyzePendingJournalIfNeeded() async {
    guard journal.analysisStatus == .pending else {
      return
    }

    await runAnalysis()
  }

  func retryAnalysis() async {
    guard journal.canRetryAnalysis else {
      return
    }

    await runAnalysis()
  }

  func deleteJournal() {
    pausePlayback()
    deleteOutcome = deletionCoordinator.delete(journal)
  }

  private func runAnalysis() async {
    guard !isRetryingAnalysis else {
      return
    }

    isRetryingAnalysis = true
    defer { isRetryingAnalysis = false }

    let result = await analysisRetryCoordinator.analyze(journal)
    if let persistedSpeechCueSamples = result.persistedSpeechCueSamples {
      playbackCoordinator.replaceSpeechCueSamples(persistedSpeechCueSamples)
    }
    analysisRetryError = result.persistenceError
  }

  private let playbackCoordinator: JournalPlaybackCoordinator
  private let analysisRetryCoordinator: JournalAnalysisRetryCoordinator
  private let deletionCoordinator: JournalDeletionCoordinator

}
