
import Foundation

struct EyeLook: Equatable, Sendable {

  let up: Float
  let down: Float
  let left: Float
  let right: Float

  nonisolated init(up: Float = 0, down: Float = 0, left: Float = 0, right: Float = 0) {
    self.up = up
    self.down = down
    self.left = left
    self.right = right
  }

  nonisolated init(direction: EyeDirection) {
    switch direction {
    case .straight:
      self.init()
    case .right:
      self.init(right: 1)
    case .left:
      self.init(left: 1)
    case .upRight:
      self.init(up: 1, right: 1)
    case .downRight:
      self.init(down: 1, right: 1)
    case .upLeft:
      self.init(up: 1, left: 1)
    case .downLeft:
      self.init(down: 1, left: 1)
    }
  }

  var direction: EyeDirection {
    if left > threshold {
      return up > threshold ? .upLeft : down > threshold ? .downLeft : .left
    } else if right > threshold {
      return up > threshold ? .upRight : down > threshold ? .downRight : .right
    }

    return .straight
  }

  private let threshold: Float = 0.22

}
