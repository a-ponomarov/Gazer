
import Foundation

struct EyeCueSample: Codable, Hashable {

  let timeInterval: TimeInterval
  let directionRawValue: String

  init(timeInterval: TimeInterval, direction: EyeDirection) {
    self.timeInterval = max(0, timeInterval)
    self.directionRawValue = direction.rawValue
  }

  var direction: EyeDirection {
    EyeDirection(rawValue: directionRawValue) ?? .straight
  }

}

extension Array where Element == EyeCueSample {

  var encodedData: Data? {
    try? JSONEncoder().encode(self)
  }

  static func decoded(from data: Data?) -> [EyeCueSample] {
    guard let data else {
      return []
    }

    return (try? JSONDecoder().decode([EyeCueSample].self, from: data)) ?? []
  }

}
