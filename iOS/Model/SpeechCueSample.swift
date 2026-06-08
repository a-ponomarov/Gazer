
import Foundation

nonisolated struct SpeechCueSample: Codable, Hashable, Sendable {

  let text: String
  let startTime: TimeInterval
  let duration: TimeInterval
  let confidence: Double?
  let representationalSystem: RepresentationalSystem?

  init(
    text: String,
    startTime: TimeInterval,
    duration: TimeInterval,
    confidence: Double? = nil,
    representationalSystem: RepresentationalSystem? = nil
  ) {
    self.text = text
    self.startTime = max(0, startTime)
    self.duration = max(0, duration)
    self.confidence = confidence
    self.representationalSystem = representationalSystem
  }

}

extension Array where Element == SpeechCueSample {

  var encodedData: Data? {
    try? JSONEncoder().encode(self)
  }

  static func decoded(from data: Data?) -> [SpeechCueSample] {
    guard let data else {
      return []
    }

    return (try? JSONDecoder().decode([SpeechCueSample].self, from: data)) ?? []
  }

}
