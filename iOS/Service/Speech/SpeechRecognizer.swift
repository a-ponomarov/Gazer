
import CoreMedia
import Foundation
import Observation
import os

@Observable
@MainActor
final class SpeechRecognizer: SpeechRecognizing {

  var transcription = String.empty
  var volatileTranscription = String.empty
  var speechCueSamples: [SpeechCueSample] = []
  var availability = SpeechRecognitionAvailability.checking

  @ObservationIgnored private nonisolated let pipeline = SpeechAudioPipeline()
  @ObservationIgnored private var eventTask: Task<Void, Never>?

  var error: String? {
    availability.message
  }

  var displayTranscription: String {
    guard !volatileTranscription.isEmpty else {
      return transcription
    }

    return transcription.isEmpty ? volatileTranscription : transcription + String.space + volatileTranscription
  }

  init() {
    eventTask = Task { [weak self, events = pipeline.events] in
      for await event in events {
        self?.apply(event)
      }
    }
    Task { await prepareForRecording() }
  }

  isolated deinit {
    eventTask?.cancel()
    Task { [pipeline] in
      await pipeline.resetPipeline()
    }
  }

  func clearTranscription() {
    transcription = String.empty
    volatileTranscription = String.empty
    speechCueSamples = []
  }

  func prepareForRecording() async {
    if availability == .available, await pipeline.isConfigured {
      return
    }

    await pipeline.prepareForRecording()
  }

  func beginRecordingTimeline() {
    clearTranscription()
  }

  func finishRecordingTimeline() async {
    await pipeline.finishRecordingTimeline()
  }

  func recoverRecordingTimelineAfterInterruption() async {
    volatileTranscription = String.empty
    await pipeline.recoverAfterInterruption()
  }

  nonisolated func append(audioSampleBuffer: CMSampleBuffer, recordingTimestamp: TimeInterval) {
    pipeline.append(audioSampleBuffer, recordingTimestamp: recordingTimestamp)
  }

  private func apply(_ event: SpeechRecognitionPipelineEvent) {
    switch event {
    case let .availabilityChanged(availability):
      self.availability = availability
    case let .partialTranscription(text):
      volatileTranscription = text
    case let .finalTranscription(text, samples):
      transcription += (transcription.isEmpty ? String.empty : String.space) + text
      speechCueSamples.append(contentsOf: samples)
      volatileTranscription = String.empty
    case let .recognitionFailed(message):
      availability = .recognitionFailed(message)
    }
  }

}
