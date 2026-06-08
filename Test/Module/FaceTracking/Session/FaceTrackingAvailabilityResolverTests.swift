
import AVFoundation
import Testing
@testable import Gazer

@MainActor
struct FaceTrackingAvailabilityResolverTests {

  @Test func unsupportedFaceTrackingReturnsUnsupported() async {
    let resolver = FaceTrackingAvailabilityResolver(
      isFaceTrackingSupported: { false },
      cameraAuthorizationStatus: { .authorized },
      requestCameraAccess: { true }
    )

    let availability = await resolver.resolve()

    #expect(availability == .arFaceTrackingUnsupported)
  }

  @Test func authorizedCameraReturnsAvailable() async {
    let resolver = FaceTrackingAvailabilityResolver(
      isFaceTrackingSupported: { true },
      cameraAuthorizationStatus: { .authorized },
      requestCameraAccess: { false }
    )

    let availability = await resolver.resolve()

    #expect(availability == .available)
  }

  @Test func deniedAndRestrictedCameraStatusesMapToUnavailableStates() async {
    let deniedResolver = makeResolver(cameraAuthorizationStatus: .denied)
    let restrictedResolver = makeResolver(cameraAuthorizationStatus: .restricted)

    #expect(await deniedResolver.resolve() == .cameraDenied)
    #expect(await restrictedResolver.resolve() == .cameraRestricted)
  }

  @Test func undeterminedCameraRequestsAccess() async {
    var didRequestAccess = false
    let resolver = FaceTrackingAvailabilityResolver(
      isFaceTrackingSupported: { true },
      cameraAuthorizationStatus: { .notDetermined },
      requestCameraAccess: {
        didRequestAccess = true
        return true
      }
    )

    let availability = await resolver.resolve()

    #expect(didRequestAccess)
    #expect(availability == .available)
  }

  @Test func rejectedCameraAccessReturnsDenied() async {
    let resolver = FaceTrackingAvailabilityResolver(
      isFaceTrackingSupported: { true },
      cameraAuthorizationStatus: { .notDetermined },
      requestCameraAccess: { false }
    )

    let availability = await resolver.resolve()

    #expect(availability == .cameraDenied)
  }

#if DEBUG
  @Test func uiTestOverridesMapToDeterministicAvailability() {
    #expect(
      FaceTrackingAvailabilityResolver.availability(
        for: UITestOverrides(launchArguments: ["-uiTestUnsupportedDevice"])
      ) == .arFaceTrackingUnsupported
    )
    #expect(
      FaceTrackingAvailabilityResolver.availability(
        for: UITestOverrides(launchArguments: ["-uiTestCameraDenied"])
      ) == .cameraDenied
    )
    #expect(
      FaceTrackingAvailabilityResolver.availability(
        for: UITestOverrides(launchArguments: ["-uiTestMicDenied"])
      ) == .available
    )
    #expect(
      FaceTrackingAvailabilityResolver.availability(for: .disabled) == nil
    )
  }
#endif

  private func makeResolver(cameraAuthorizationStatus: AVAuthorizationStatus) -> FaceTrackingAvailabilityResolver {
    FaceTrackingAvailabilityResolver(
      isFaceTrackingSupported: { true },
      cameraAuthorizationStatus: { cameraAuthorizationStatus },
      requestCameraAccess: { false }
    )
  }

}
