
import Foundation

@MainActor
struct EyeCueSampler {

  private(set) var samples: [EyeCueSample] = []

  init(sampleInterval: TimeInterval = 0.2) {
    self.sampleInterval = sampleInterval
  }

  mutating func reset() {
    samples = []
    lastSampleTime = nil
  }

  @discardableResult
  mutating func recordSample(
    at timeInterval: TimeInterval,
    direction: EyeDirection,
    force: Bool = false
  ) -> Bool {
    if !force, let lastSampleTime, timeInterval - lastSampleTime < sampleInterval {
      return false
    }

    samples.append(EyeCueSample(timeInterval: timeInterval, direction: direction))
    lastSampleTime = timeInterval
    return true
  }

  private let sampleInterval: TimeInterval
  private var lastSampleTime: TimeInterval?

}
