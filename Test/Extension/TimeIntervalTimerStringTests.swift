
import Foundation
import Testing
@testable import Gazer

struct TimeIntervalTimerStringTests {

  @Test func timerStringFormatsMinutesAndSeconds() {
    #expect(TimeInterval(0).timerString == "0:00")
    #expect(TimeInterval(9).timerString == "0:09")
    #expect(TimeInterval(65).timerString == "1:05")
    #expect(TimeInterval(3_661).timerString == "61:01")
  }

}
