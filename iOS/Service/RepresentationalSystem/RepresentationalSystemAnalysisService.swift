
import Foundation

struct RepresentationalSystemAnalysisResult: Equatable {

  let status: GazerSchemaV1.AnalysisStatus
  let failureReason: RepresentationalSystemAnalysisError?
  let speechCueSamples: [SpeechCueSample]

}

@MainActor
protocol RepresentationalSystemAnalyzing: AnyObject {

  func analyze(
    transcription: String,
    speechCueSamples: [SpeechCueSample],
    speechRecognitionError: String?
  ) async -> RepresentationalSystemAnalysisResult

}

@MainActor
final class RepresentationalSystemAnalysisService: RepresentationalSystemAnalyzing {

  init(reader: any RepresentationalSystemReading) {
    self.reader = reader
  }

  func analyze(
    transcription: String,
    speechCueSamples: [SpeechCueSample],
    speechRecognitionError: String? = nil
  ) async -> RepresentationalSystemAnalysisResult {
    let trimmedTranscription = transcription.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmedTranscription.isEmpty else {
      return RepresentationalSystemAnalysisResult(
        status: speechRecognitionError == nil ? .emptyTranscript : .unavailable,
        failureReason: nil,
        speechCueSamples: speechCueSamples
      )
    }

    if let availabilityError = reader.availabilityError {
      return RepresentationalSystemAnalysisResult(
        status: availabilityError.analysisStatus,
        failureReason: availabilityError,
        speechCueSamples: speechCueSamples
      )
    }

    let result = await reader.read(
      transcription: transcription,
      speechCueSamples: speechCueSamples
    )

    if let error = result.error {
      return RepresentationalSystemAnalysisResult(
        status: error.analysisStatus,
        failureReason: error,
        speechCueSamples: result.speechCueSamples
      )
    }

    let status: GazerSchemaV1.AnalysisStatus = result.speechCueSamples.contains {
      $0.representationalSystem != nil
    } ? .completed : .unavailable

    return RepresentationalSystemAnalysisResult(
      status: status,
      failureReason: nil,
      speechCueSamples: result.speechCueSamples
    )
  }

  private let reader: any RepresentationalSystemReading

}
