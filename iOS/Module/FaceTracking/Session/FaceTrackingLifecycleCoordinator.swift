
import SwiftUI

struct FaceTrackingLifecycleCoordinator {

  func interruptionReason(for scenePhase: ScenePhase) -> RecordingInterruptionReason? {
    switch scenePhase {
    case .active:
      nil
    case .inactive:
      nil
    case .background:
      .sceneWasBackgrounded
    @unknown default:
      nil
    }
  }

}
