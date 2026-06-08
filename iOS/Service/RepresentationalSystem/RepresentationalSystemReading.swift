
import Foundation

struct RepresentationalSystemReadingResult: Equatable {

  var speechCueSamples: [SpeechCueSample]
  var error: RepresentationalSystemAnalysisError?

  init(
    speechCueSamples: [SpeechCueSample] = [],
    error: RepresentationalSystemAnalysisError? = nil
  ) {
    self.speechCueSamples = speechCueSamples
    self.error = error
  }

}

@MainActor
protocol RepresentationalSystemReading: AnyObject {

  var availabilityError: RepresentationalSystemAnalysisError? { get }

  func read(
    transcription: String,
    speechCueSamples: [SpeechCueSample]
  ) async -> RepresentationalSystemReadingResult

}
