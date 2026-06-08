
import AVFoundation
import CoreMedia
import Foundation
@testable import Gazer

@MainActor
final class SpeechRecognizerDouble: SpeechRecognizing {

  var transcription: String
  var volatileTranscription = ""
  var speechCueSamples: [SpeechCueSample]
  var availability: SpeechRecognitionAvailability
  private(set) var didBeginRecordingTimeline = false
  private(set) var didFinishRecordingTimeline = false
  private(set) var didRecoverRecordingTimelineAfterInterruption = false
  private(set) var didClearTranscription = false

  nonisolated var appendedAudioSampleBufferCount: Int {
    appendLock.withLock { _appendedAudioSampleBufferCount }
  }

  nonisolated var appendedRecordingTimestamps: [TimeInterval] {
    appendLock.withLock { _appendedRecordingTimestamps }
  }

  init(
    transcription: String = "",
    speechCueSamples: [SpeechCueSample] = [],
    availability: SpeechRecognitionAvailability = .available
  ) {
    self.transcription = transcription
    self.speechCueSamples = speechCueSamples
    self.availability = availability
  }

  var error: String? {
    availability.message
  }

  var displayTranscription: String {
    guard !volatileTranscription.isEmpty else {
      return transcription
    }

    return transcription.isEmpty ? volatileTranscription : transcription + " " + volatileTranscription
  }

  func clearTranscription() {
    didClearTranscription = true
    transcription = ""
    volatileTranscription = ""
    speechCueSamples = []
  }

  func prepareForRecording() async {}

  func beginRecordingTimeline() {
    didBeginRecordingTimeline = true
  }

  func finishRecordingTimeline() async {
    didFinishRecordingTimeline = true
  }

  func recoverRecordingTimelineAfterInterruption() async {
    didRecoverRecordingTimelineAfterInterruption = true
  }

  nonisolated func append(audioSampleBuffer: CMSampleBuffer, recordingTimestamp: TimeInterval) {
    appendLock.withLock {
      _appendedAudioSampleBufferCount += 1
      _appendedRecordingTimestamps.append(recordingTimestamp)
    }
  }

  private let appendLock = NSLock()
  private nonisolated(unsafe) var _appendedAudioSampleBufferCount = 0
  private nonisolated(unsafe) var _appendedRecordingTimestamps: [TimeInterval] = []

}
