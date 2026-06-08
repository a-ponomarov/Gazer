
import Foundation

enum SpeechRecognitionAvailability: Equatable, Sendable {

  case checking
  case available
  case unsupportedLocale
  case setupFailed(String)
  case recognitionFailed(String)

  var message: String? {
    switch self {
    case .checking, .available:
      nil
    case .unsupportedLocale:
      String.speechUnsupportedLocaleMessage
    case let .setupFailed(message), let .recognitionFailed(message):
      message
    }
  }

}
