
import Foundation
import Observation

@MainActor
@Observable
final class RecordingDurationTracker {

  private(set) var duration: TimeInterval = 0

  var elapsedTime: TimeInterval? {
    guard isRunning else {
      return nil
    }

    return duration
  }

  func start() {
    duration = 0
    isRunning = true
  }

  func stop() {
    isRunning = false
  }

  func reset() {
    duration = 0
    isRunning = false
  }

  func updateDuration(to recordingTimestamp: TimeInterval) {
    guard isRunning else {
      return
    }

    duration = max(duration, recordingTimestamp)
  }

  private var isRunning = false

}
