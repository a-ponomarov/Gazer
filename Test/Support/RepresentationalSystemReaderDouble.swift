
@testable import Gazer

@MainActor
final class RepresentationalSystemReaderDouble: RepresentationalSystemReading {

  var speechCueSamples: [SpeechCueSample]
  var availabilityError: RepresentationalSystemAnalysisError?
  var error: RepresentationalSystemAnalysisError?
  private(set) var didRead = false

  init(
    speechCueSamples: [SpeechCueSample] = [],
    availabilityError: RepresentationalSystemAnalysisError? = nil,
    error: RepresentationalSystemAnalysisError? = nil
  ) {
    self.speechCueSamples = speechCueSamples
    self.availabilityError = availabilityError
    self.error = error
  }

  func read(
    transcription: String,
    speechCueSamples: [SpeechCueSample]
  ) async -> RepresentationalSystemReadingResult {
    didRead = true
    return RepresentationalSystemReadingResult(
      speechCueSamples: self.speechCueSamples,
      error: error
    )
  }

}
