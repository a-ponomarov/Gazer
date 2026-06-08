
import FoundationModels
import Testing
@testable import Gazer

@MainActor
struct RepresentationalSystemAnalysisErrorTests {

  @Test func analysisErrorsMapAvailabilityToFailureReason() {
    #expect(RepresentationalSystemAnalysisError(availability: .available) == nil)
    #expect(
      RepresentationalSystemAnalysisError(availability: .unavailable(.deviceNotEligible))
        == .deviceNotEligible
    )
    #expect(
      RepresentationalSystemAnalysisError(availability: .unavailable(.appleIntelligenceNotEnabled))
        == .appleIntelligenceNotEnabled
    )
    #expect(
      RepresentationalSystemAnalysisError(availability: .unavailable(.modelNotReady))
        == .modelNotReady
    )
  }

  @Test func analysisErrorsMapGenerationErrorsToFailureReason() {
    let context = LanguageModelSession.GenerationError.Context(debugDescription: "Unit test")
    let mappings: [(LanguageModelSession.GenerationError, RepresentationalSystemAnalysisError)] = [
      (.assetsUnavailable(context), .assetsUnavailable),
      (.unsupportedLanguageOrLocale(context), .unsupportedLanguageOrLocale),
      (.guardrailViolation(context), .guardrailViolation),
      (.exceededContextWindowSize(context), .exceededContextWindowSize),
      (.decodingFailure(context), .decodingFailure),
      (.unsupportedGuide(context), .unsupportedGuide),
      (.concurrentRequests(context), .concurrentRequests),
      (.rateLimited(context), .rateLimited)
    ]

    for (generationError, analysisError) in mappings {
      #expect(RepresentationalSystemAnalysisError(error: generationError) == analysisError)
    }
  }

  @Test func analysisErrorsExposePersistedStatusAndRetryability() {
    let expectedStatuses: [(RepresentationalSystemAnalysisError, GazerSchemaV1.AnalysisStatus)] = [
      (.deviceNotEligible, .deviceNotEligible),
      (.appleIntelligenceNotEnabled, .appleIntelligenceNotEnabled),
      (.modelNotReady, .modelNotReady),
      (.assetsUnavailable, .modelNotReady),
      (.unsupportedLanguageOrLocale, .unsupportedLanguage),
      (.guardrailViolation, .safetyBlocked),
      (.refusal, .safetyBlocked),
      (.rateLimited, .generationFailed)
    ]

    for (analysisError, analysisStatus) in expectedStatuses {
      #expect(analysisError.analysisStatus == analysisStatus)
    }

    for analysisError in retryableAnalysisErrors {
      #expect(analysisError.isRetryable)
    }

    for analysisError in nonRetryableAnalysisErrors {
      #expect(!analysisError.isRetryable)
    }
  }

  private let retryableAnalysisErrors: [RepresentationalSystemAnalysisError] = [
    .modelNotReady,
    .assetsUnavailable,
    .rateLimited,
    .concurrentRequests,
    .unknown
  ]

  private let nonRetryableAnalysisErrors: [RepresentationalSystemAnalysisError] = [
    .deviceNotEligible,
    .appleIntelligenceNotEnabled,
    .unsupportedLanguageOrLocale,
    .guardrailViolation,
    .refusal
  ]

}
