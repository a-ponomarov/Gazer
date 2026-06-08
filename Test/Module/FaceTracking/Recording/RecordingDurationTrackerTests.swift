
import Foundation
import Testing
@testable import Gazer

@MainActor
struct RecordingDurationTrackerTests {

  @Test func startResetsDurationAndExposesElapsedTime() throws {
    let tracker = RecordingDurationTracker()

    tracker.start()

    #expect(tracker.duration == 0)
    #expect(try #require(tracker.elapsedTime) == 0)
  }

  @Test func updateDurationStoresRecordingTimelineTime() {
    let tracker = RecordingDurationTracker()

    tracker.start()
    tracker.updateDuration(to: 2.25)

    #expect(tracker.duration == 2.25)
  }

  @Test func updateDurationDoesNotMoveBackwards() {
    let tracker = RecordingDurationTracker()

    tracker.start()
    tracker.updateDuration(to: 4)
    tracker.updateDuration(to: 2)

    #expect(tracker.duration == 4)
  }

  @Test func stopKeepsFinalRecordingTimelineDuration() {
    let tracker = RecordingDurationTracker()

    tracker.start()
    tracker.updateDuration(to: 4)
    tracker.stop()

    #expect(tracker.duration == 4)
    #expect(tracker.elapsedTime == nil)
  }

  @Test func resetClearsDurationAndElapsedTime() {
    let tracker = RecordingDurationTracker()

    tracker.start()
    tracker.updateDuration(to: 2)
    tracker.reset()

    #expect(tracker.duration == 0)
    #expect(tracker.elapsedTime == nil)
  }

}
