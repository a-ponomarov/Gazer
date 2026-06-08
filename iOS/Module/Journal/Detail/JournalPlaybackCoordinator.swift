
import AVFoundation
import AVKit
import Foundation
import Observation

@MainActor
@Observable
final class JournalPlaybackCoordinator {

  init(journal: GazerSchemaV1.Journal) {
    self.videoURL = journal.videoURL
    self.fallbackVideoDuration = journal.duration
    self.eyeCueSamplesData = journal.eyeCueSamplesData
    self.speechCueSamplesData = journal.speechCueSamplesData
  }

  private(set) var player: AVPlayer?
  private(set) var eyeCueSamples: [EyeCueSample] = []
  private(set) var speechCueSamples: [SpeechCueSample] = []
  private(set) var playbackEyeCueSample: EyeCueSample?
  private(set) var playbackEyeLook = EyeLook()
  private(set) var playbackSpeechCueSample: SpeechCueSample?
  private(set) var playbackSpeechCueSampleIndex: Int?
  var currentPlaybackTime: TimeInterval = 0
  private(set) var videoDuration: TimeInterval = 0
  var isSliderEditing = false
  private var isSeeking = false

  var isVideoPresent: Bool {
    FileManager.default.fileExists(atPath: videoURL.path)
  }

  var playbackSliderUpperBound: TimeInterval {
    max(videoDuration, 0.1)
  }

  var hasPlaybackMetrics: Bool {
    !eyeCueSamples.isEmpty || !speechCueSamples.isEmpty
  }

  func loadTimelineSamples() {
    eyeCueSamples = [EyeCueSample].decoded(from: eyeCueSamplesData)
    speechCueSamples = [SpeechCueSample].decoded(from: speechCueSamplesData)
    updatePlaybackMetrics(at: 0)
  }

  func loadPlayerIfNeeded() {
    guard isVideoPresent, player == nil else {
      return
    }

    player = AVPlayer(url: videoURL)
  }

  func loadVideoDuration() async {
    guard isVideoPresent else {
      return
    }

    let asset = AVURLAsset(url: videoURL)
    do {
      let duration = try await asset.load(.duration).seconds
      guard duration.isFinite, duration > 0 else {
        return
      }

      videoDuration = duration
    } catch {
      videoDuration = fallbackVideoDuration
    }
  }

  func syncPlaybackMetrics() async {
    while !Task.isCancelled {
      if let player, !isSliderEditing, !isSeeking {
        currentPlaybackTime = clampedPlaybackTime(player.currentTime().seconds)
        updatePlaybackMetrics(at: currentPlaybackTime)
      }

      try? await Task.sleep(nanoseconds: 100_000_000)
    }
  }

  func pausePlayback() {
    player?.pause()
  }

  func beginSliderEditing() {
    player?.pause()
    isSliderEditing = true
  }

  func endSliderEditing() {
    isSliderEditing = false
  }

  func seek(to timeInterval: TimeInterval) {
    let seekTime = clampedPlaybackTime(timeInterval)
    currentPlaybackTime = seekTime
    updatePlaybackMetrics(at: seekTime)

    guard let player else {
      return
    }

    isSeeking = true
    player.seek(
      to: CMTime(seconds: seekTime, preferredTimescale: CMTimeScale(NSEC_PER_SEC)),
      toleranceBefore: .zero,
      toleranceAfter: .zero
    ) { [weak self] _ in
      Task { @MainActor in
        guard let self else {
          return
        }

        self.currentPlaybackTime = seekTime
        self.updatePlaybackMetrics(at: seekTime)
        self.isSeeking = false
      }
    }
  }

  func replaceSpeechCueSamples(_ speechCueSamples: [SpeechCueSample]) {
    self.speechCueSamples = speechCueSamples
    updatePlaybackMetrics(at: currentPlaybackTime)
  }

  func eyeCueSample(forSpeechCueSampleAt index: Int) -> EyeCueSample? {
    guard speechCueSamples.indices.contains(index) else {
      return nil
    }

    return eyeCueSample(at: speechCueSamples[index].startTime)
  }

  private let videoURL: URL
  private let fallbackVideoDuration: TimeInterval
  private let eyeCueSamplesData: Data?
  private let speechCueSamplesData: Data?

  private func clampedPlaybackTime(_ timeInterval: TimeInterval) -> TimeInterval {
    min(max(0, timeInterval), playbackSliderUpperBound)
  }

  private func updatePlaybackMetrics(at timeInterval: TimeInterval) {
    updatePlaybackEyeMetric(at: timeInterval)
    updatePlaybackSpeechMetric(at: timeInterval)
  }

  private func updatePlaybackEyeMetric(at timeInterval: TimeInterval) {
    let sample = eyeCueSample(at: timeInterval)

    guard playbackEyeCueSample != sample else {
      return
    }

    playbackEyeCueSample = sample
    playbackEyeLook = EyeLook(direction: sample?.direction ?? .straight)
  }

  private func eyeCueSample(at timeInterval: TimeInterval) -> EyeCueSample? {
    let sampleIndex = eyeCueSamples.indices.last { eyeCueSamples[$0].timeInterval <= timeInterval }
      ?? eyeCueSamples.indices.first
    return sampleIndex.map { eyeCueSamples[$0] }
  }

  private func updatePlaybackSpeechMetric(at timeInterval: TimeInterval) {
    let sampleIndex = speechCueSamples.indices.last { speechCueSamples[$0].startTime <= timeInterval }
    let sample = sampleIndex.map { speechCueSamples[$0] }

    guard playbackSpeechCueSampleIndex != sampleIndex || playbackSpeechCueSample != sample else {
      return
    }

    playbackSpeechCueSampleIndex = sampleIndex
    playbackSpeechCueSample = sample
  }

}
