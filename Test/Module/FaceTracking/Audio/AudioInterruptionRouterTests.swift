
import AVFoundation
import Testing
@testable import Gazer

@MainActor
struct AudioInterruptionRouterTests {

  @Test func mapsKnownAudioInterruptionReasons() {
    #expect(AudioInterruptionRouter.mappedInterruptionReason(from: nil) == .default)
    #expect(AudioInterruptionRouter.mappedInterruptionReason(from: .default) == .default)
    #expect(AudioInterruptionRouter.mappedInterruptionReason(from: .builtInMicMuted) == .builtInMicMuted)
    #expect(AudioInterruptionRouter.mappedInterruptionReason(from: .routeDisconnected) == .routeDisconnected)
  }

  @Test func beganInterruptionInvokesCallbackWithMappedReason() {
    var receivedReason: RecordingInterruptionReason?
    let router = AudioInterruptionRouter(
      onInterruptionBegan: { reason in
        receivedReason = reason
      },
      onInterruptionEnded: {}
    )

    router.handle(type: .began, reason: .routeDisconnected)

    #expect(receivedReason == .routeDisconnected)
  }

  @Test func endedInterruptionDoesNotInvokeCallback() {
    var didBeginInterruption = false
    let router = AudioInterruptionRouter(
      onInterruptionBegan: { _ in
        didBeginInterruption = true
      },
      onInterruptionEnded: {}
    )

    router.handle(type: .ended, reason: nil)

    #expect(!didBeginInterruption)
  }

  @Test func endedInterruptionInvokesEndedCallback() {
    var didEndInterruption = false
    let router = AudioInterruptionRouter(
      onInterruptionBegan: { _ in },
      onInterruptionEnded: {
        didEndInterruption = true
      }
    )

    router.handle(type: .ended, reason: nil)

    #expect(didEndInterruption)
  }

}
