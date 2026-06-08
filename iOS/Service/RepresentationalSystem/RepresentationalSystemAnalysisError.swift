
import Foundation
import FoundationModels

enum RepresentationalSystemAnalysisError: String, Error, Codable, Equatable, CaseIterable {

  case deviceNotEligible
  case appleIntelligenceNotEnabled
  case modelNotReady
  case assetsUnavailable
  case unsupportedLanguageOrLocale
  case guardrailViolation
  case refusal
  case exceededContextWindowSize
  case decodingFailure
  case unsupportedGuide
  case concurrentRequests
  case rateLimited
  case unknown

  init?(availability: SystemLanguageModel.Availability) {
    switch availability {
    case .available:
      return nil
    case .unavailable(.deviceNotEligible):
      self = .deviceNotEligible
    case .unavailable(.appleIntelligenceNotEnabled):
      self = .appleIntelligenceNotEnabled
    case .unavailable(.modelNotReady):
      self = .modelNotReady
    case .unavailable:
      self = .unknown
    }
  }

  init(error: Error) {
    guard let generationError = error as? LanguageModelSession.GenerationError else {
      self = .unknown
      return
    }

    switch generationError {
    case .assetsUnavailable:
      self = .assetsUnavailable
    case .unsupportedLanguageOrLocale:
      self = .unsupportedLanguageOrLocale
    case .guardrailViolation:
      self = .guardrailViolation
    case .refusal:
      self = .refusal
    case .exceededContextWindowSize:
      self = .exceededContextWindowSize
    case .decodingFailure:
      self = .decodingFailure
    case .unsupportedGuide:
      self = .unsupportedGuide
    case .concurrentRequests:
      self = .concurrentRequests
    case .rateLimited:
      self = .rateLimited
    @unknown default:
      self = .unknown
    }
  }

  var message: String {
    switch self {
    case .deviceNotEligible:
      String.appleIntelligenceUnsupportedOnDeviceMessage
    case .appleIntelligenceNotEnabled:
      String.appleIntelligenceNotEnabledMessage
    case .modelNotReady:
      String.speechPatternsModelNotReadyMessage
    case .assetsUnavailable:
      String.speechPatternsAssetsUnavailableMessage
    case .unsupportedLanguageOrLocale:
      String.transcriptLanguageUnsupportedMessage
    case .guardrailViolation, .refusal:
      String.speechPatternAnalysisBlockedForSafetyMessage
    case .exceededContextWindowSize:
      String.transcriptTooLongForOnDeviceAnalysisMessage
    case .decodingFailure, .unsupportedGuide, .concurrentRequests, .unknown:
      String.speechPatternAnalysisFailedMessage
    case .rateLimited:
      String.speechPatternAnalysisRateLimitedMessage
    }
  }

  var analysisStatus: GazerSchemaV1.AnalysisStatus {
    switch self {
    case .deviceNotEligible:
      .deviceNotEligible
    case .appleIntelligenceNotEnabled:
      .appleIntelligenceNotEnabled
    case .modelNotReady, .assetsUnavailable:
      .modelNotReady
    case .unsupportedLanguageOrLocale:
      .unsupportedLanguage
    case .guardrailViolation, .refusal:
      .safetyBlocked
    case .exceededContextWindowSize, .decodingFailure, .unsupportedGuide, .concurrentRequests, .rateLimited, .unknown:
      .generationFailed
    }
  }

  var isRetryable: Bool {
    switch self {
    case .modelNotReady, .assetsUnavailable, .rateLimited, .concurrentRequests, .unknown:
      true
    case .deviceNotEligible, .appleIntelligenceNotEnabled, .unsupportedLanguageOrLocale,
         .guardrailViolation, .refusal, .exceededContextWindowSize, .decodingFailure, .unsupportedGuide:
      false
    }
  }

}
