
import ARKit
import CoreMedia
import Testing
@testable import Gazer

struct FaceTrackingSessionRouterTests {

  @Test func emptyAnchorUpdateDoesNotEmitEyeLook() {
    var didEmitEyeLook = false
    let router = makeRouter(onEyeLook: { _ in didEmitEyeLook = true })

    router.session(ARSession(), didUpdate: [])

    #expect(!didEmitEyeLook)
  }

  @Test func sessionInterruptionInvokesCallback() {
    var didInterrupt = false
    let router = makeRouter(onSessionInterrupted: { didInterrupt = true })

    router.sessionWasInterrupted(ARSession())

    #expect(didInterrupt)
  }

  @Test func sessionFailureInvokesCallback() {
    var didFail = false
    let router = makeRouter(onSessionFailed: { didFail = true })

    router.session(ARSession(), didFailWithError: RecordingTestError.finishFailed)

    #expect(didFail)
  }

  @Test func sessionInterruptionEndedInvokesCallback() {
    var didEndInterruption = false
    let router = makeRouter(onSessionInterruptionEnded: { didEndInterruption = true })

    router.sessionInterruptionEnded(ARSession())

    #expect(didEndInterruption)
  }

  @Test func videoFrameAvailabilityInvokesCallback() {
    var receivedTimestamp: TimeInterval?
    let router = makeRouter(onVideoFrameAvailability: { receivedTimestamp = $0 })

    router.sessionDidUpdateVideoFrameAvailability(timestamp: 1.25)

    #expect(receivedTimestamp == 1.25)
  }

  @Test func audioSampleAvailabilityInvokesCallback() {
    var didReceiveAudioSampleAvailability = false
    let router = makeRouter(onAudioSampleAvailability: { didReceiveAudioSampleAvailability = true })

    router.sessionDidUpdateAudioSampleAvailability()

    #expect(didReceiveAudioSampleAvailability)
  }

  private func makeRouter(
    onEyeLook: @escaping (EyeLook) -> Void = { _ in },
    onAudioSampleAvailability: @escaping () -> Void = {},
    onAudioSample: @escaping (CMSampleBuffer, TimeInterval?) -> Void = { _, _ in },
    onVideoFrameAvailability: @escaping (TimeInterval) -> Void = { _ in },
    onVideoFrame: @escaping (TimeInterval, CVPixelBuffer) -> Void = { _, _ in },
    onSessionInterrupted: @escaping () -> Void = {},
    onSessionInterruptionEnded: @escaping () -> Void = {},
    onSessionFailed: @escaping () -> Void = {}
  ) -> FaceTrackingSessionRouter {
    FaceTrackingSessionRouter(
      onEyeLook: onEyeLook,
      onAudioSampleAvailability: onAudioSampleAvailability,
      onAudioSample: onAudioSample,
      onVideoFrameAvailability: onVideoFrameAvailability,
      onVideoFrame: onVideoFrame,
      onSessionInterrupted: onSessionInterrupted,
      onSessionInterruptionEnded: onSessionInterruptionEnded,
      onSessionFailed: onSessionFailed
    )
  }

}
