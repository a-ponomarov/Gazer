
import Foundation
import FoundationModels

@Generable(description: "representational system")
enum RepresentationalSystem: String, CaseIterable, Codable, Hashable, Sendable {
  case visual
  case auditory
  case kinesthetic
  case digital
}
