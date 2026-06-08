
import Foundation
import FoundationModels
import OSLog

@MainActor
final class RepresentationalSystemReader: RepresentationalSystemReading {

  var availabilityError: RepresentationalSystemAnalysisError? {
    RepresentationalSystemAnalysisError(availability: model.availability)
  }

  func read(
    transcription: String,
    speechCueSamples: [SpeechCueSample] = []
  ) async -> RepresentationalSystemReadingResult {
    let trimmedTranscription = transcription.trimmingCharacters(in: .whitespacesAndNewlines)

    guard !trimmedTranscription.isEmpty else {
      AppLog.foundationModels.info("Skipping representational system analysis for empty transcription")
      return RepresentationalSystemReadingResult()
    }

    if let availabilityError {
      AppLog.foundationModels.warning("FoundationModels unavailable: \(availabilityError.rawValue, privacy: .public)")
      return RepresentationalSystemReadingResult(
        speechCueSamples: speechCueSamples,
        error: availabilityError
      )
    }

    AppLog.foundationModels.info("Starting representational system analysis for \(speechCueSamples.count, privacy: .public) speech samples")

    do {
      let classified = try await systems(for: speechCueSamples)
      AppLog.foundationModels.info("Representational system analysis completed")
      return RepresentationalSystemReadingResult(speechCueSamples: classified)
    } catch {
      let analysisError = RepresentationalSystemAnalysisError(error: error)
      AppLog.foundationModels.error("Representational system analysis failed: \(analysisError.rawValue, privacy: .public)")
      return RepresentationalSystemReadingResult(
        speechCueSamples: speechCueSamples,
        error: analysisError
      )
    }
  }

  private func systems(for speechCueSamples: [SpeechCueSample]) async throws -> [SpeechCueSample] {
    var classifiedSamples: [SpeechCueSample] = []

    for sample in speechCueSamples {
      let trimmedText = sample.text.trimmingCharacters(in: .whitespacesAndNewlines)
      guard !trimmedText.isEmpty else {
        classifiedSamples.append(sample)
        continue
      }

      let system = try await system(for: trimmedText)
      classifiedSamples.append(
        SpeechCueSample(
          text: sample.text,
          startTime: sample.startTime,
          duration: sample.duration,
          confidence: sample.confidence,
          representationalSystem: system
        )
      )
    }

    return classifiedSamples
  }

  private func system(for transcription: String) async throws -> RepresentationalSystem? {
    let session = LanguageModelSession(model: model, instructions: Self.instructions)
    return try await session
      .respond(
        to: String.representationalSystemPrompt(transcription: transcription),
        generating: SpeechPatternClassification.self
      )
      .content
      .representationalSystem
  }

  private let model = SystemLanguageModel.default

  private static let instructions = String.representationalSystemInstructions

}

@Generable(description: "speech pattern classification")
private enum SpeechPatternClassification: String, Sendable {
  case visual
  case auditory
  case kinesthetic
  case digital
  case none

  var representationalSystem: RepresentationalSystem? {
    switch self {
    case .visual:
      .visual
    case .auditory:
      .auditory
    case .kinesthetic:
      .kinesthetic
    case .digital:
      .digital
    case .none:
      nil
    }
  }
}
