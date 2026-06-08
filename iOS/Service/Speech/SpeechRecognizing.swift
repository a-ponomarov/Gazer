
import CoreMedia
import Foundation

@MainActor
protocol SpeechRecognitionPreparing: AnyObject {

  func prepareForRecording() async

}

@MainActor
protocol SpeechRecordingTimelineControlling: AnyObject {

  var speechCueSamples: [SpeechCueSample] { get set }
  var error: String? { get }
  var displayTranscription: String { get }

  func beginRecordingTimeline()
  func finishRecordingTimeline() async
  func recoverRecordingTimelineAfterInterruption() async

}

protocol SpeechAudioBufferAccepting: AnyObject {

  nonisolated func append(audioSampleBuffer: CMSampleBuffer, recordingTimestamp: TimeInterval)

}

@MainActor
protocol SpeechTranscriptionClearing: AnyObject {

  func clearTranscription()

}

@MainActor
protocol SpeechRecognitionAvailabilityProviding: AnyObject {

  var availability: SpeechRecognitionAvailability { get }

}

protocol SpeechRecognizing: SpeechRecognitionPreparing, SpeechRecordingTimelineControlling, SpeechAudioBufferAccepting, SpeechTranscriptionClearing, SpeechRecognitionAvailabilityProviding {

  var transcription: String { get set }
  var volatileTranscription: String { get set }
  var availability: SpeechRecognitionAvailability { get set }

}
