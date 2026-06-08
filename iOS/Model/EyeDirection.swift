
import Foundation

enum EyeDirection: String {

  case straight
  case right
  case left
  case upRight
  case downRight
  case upLeft
  case downLeft

  var accessingCue: AccessingCue? {
    switch self {
    case .right:
      .auditory(.constructed)
    case .upRight:
      .visual(.constructed)
    case .downRight:
      .kinesthetic
    case .left:
      .auditory(.remembered)
    case .upLeft:
      .visual(.remembered)
    case .downLeft:
      .auditoryDigital
    case .straight:
      nil
    }
  }

}
