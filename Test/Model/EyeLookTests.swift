
import Testing
@testable import Gazer

@MainActor
struct EyeLookTests {

  @Test func eyeLookReturnsStraightBelowThreshold() {
    #expect(EyeLook().direction == .straight)
    #expect(EyeLook(up: 0.22, down: 0, left: 0, right: 0.22).direction == .straight)
  }

  @Test func eyeLookReturnsPrimaryDirectionsAboveThreshold() {
    #expect(EyeLook(right: 0.23).direction == .right)
    #expect(EyeLook(left: 0.23).direction == .left)
    #expect(EyeLook(up: 0.23, right: 0.23).direction == .upRight)
    #expect(EyeLook(down: 0.23, right: 0.23).direction == .downRight)
    #expect(EyeLook(up: 0.23, left: 0.23).direction == .upLeft)
    #expect(EyeLook(down: 0.23, left: 0.23).direction == .downLeft)
  }

}
