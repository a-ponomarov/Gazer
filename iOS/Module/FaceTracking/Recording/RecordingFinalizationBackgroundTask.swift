
import UIKit

@MainActor
final class RecordingFinalizationBackgroundTask {

  var isActive: Bool {
    taskIdentifier != .invalid
  }

  func begin(expirationHandler: @escaping @MainActor () -> Void) {
    guard taskIdentifier == .invalid else {
      return
    }

    taskIdentifier = UIApplication.shared.beginBackgroundTask(
      withName: "RecordingFinalization"
    ) {
      Task { @MainActor in
        expirationHandler()
      }
    }
  }

  func end() {
    guard taskIdentifier != .invalid else {
      return
    }

    UIApplication.shared.endBackgroundTask(taskIdentifier)
    taskIdentifier = .invalid
  }

  private var taskIdentifier = UIBackgroundTaskIdentifier.invalid

}
