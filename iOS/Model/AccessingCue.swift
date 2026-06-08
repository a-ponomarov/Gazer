
import Foundation

enum AccessingCue: Equatable, Hashable {

  case visual(Memory)
  case auditory(Memory)
  case kinesthetic
  case auditoryDigital

  enum Memory: String {
    case constructed
    case remembered
  }

  var string: String {
    switch self {
    case .visual(let memory):
      String.accessingCue(String.visualCue, memory: memory.rawValue)
    case .auditory(let memory):
      String.accessingCue(String.auditoryCue, memory: memory.rawValue)
    case .kinesthetic:
      String.kinestheticCue
    case .auditoryDigital:
      String.auditoryDigitalCue
    }
  }

}
