
import SwiftUI
import Testing
@testable import Gazer

@MainActor
struct FaceTrackingLifecycleCoordinatorTests {

  @Test func backgroundScenePhaseReturnsBackgroundInterruptionReason() {
    let coordinator = FaceTrackingLifecycleCoordinator()

    let reason = coordinator.interruptionReason(for: .background)

    #expect(reason == .sceneWasBackgrounded)
  }

  @Test func inactiveScenePhaseDoesNotInterruptRecording() {
    let coordinator = FaceTrackingLifecycleCoordinator()

    let reason = coordinator.interruptionReason(for: .inactive)

    #expect(reason == nil)
  }

  @Test func activeScenePhaseDoesNotInterruptRecording() {
    let coordinator = FaceTrackingLifecycleCoordinator()

    #expect(coordinator.interruptionReason(for: .active) == nil)
  }

}
