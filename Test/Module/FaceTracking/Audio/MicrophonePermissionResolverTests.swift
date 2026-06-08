
import AVFAudio
import Testing
@testable import Gazer

@MainActor
struct MicrophonePermissionResolverTests {

  @Test func grantedPermissionReturnsGrantedResultWithoutRequesting() async {
    var didRequestPermission = false
    let resolver = MicrophonePermissionResolver(
      recordPermission: { .granted },
      requestRecordPermission: {
        didRequestPermission = true
        return false
      }
    )

    let result = await resolver.requestPermissionIfNeeded()

    #expect(result == .granted)
    #expect(!didRequestPermission)
  }

  @Test func deniedPermissionReturnsDeniedResultWithoutRequesting() async {
    var didRequestPermission = false
    let resolver = MicrophonePermissionResolver(
      recordPermission: { .denied },
      requestRecordPermission: {
        didRequestPermission = true
        return true
      }
    )

    let result = await resolver.requestPermissionIfNeeded()

    #expect(result == .denied)
    #expect(!didRequestPermission)
  }

  @Test func undeterminedPermissionRequestsAccessAndReturnsGranted() async {
    var didRequestPermission = false
    let resolver = MicrophonePermissionResolver(
      recordPermission: { .undetermined },
      requestRecordPermission: {
        didRequestPermission = true
        return true
      }
    )

    let result = await resolver.requestPermissionIfNeeded()

    #expect(result == .granted)
    #expect(didRequestPermission)
  }

  @Test func undeterminedPermissionRequestsAccessAndReturnsDenied() async {
    let resolver = MicrophonePermissionResolver(
      recordPermission: { .undetermined },
      requestRecordPermission: { false }
    )

    let result = await resolver.requestPermissionIfNeeded()

    #expect(result == .denied)
  }

  @Test func currentPermissionStateReflectsRecordPermission() {
    #expect(makeResolver(recordPermission: .granted).currentPermissionState() == .granted)
    #expect(makeResolver(recordPermission: .undetermined).currentPermissionState() == .undetermined)
    #expect(makeResolver(recordPermission: .denied).currentPermissionState() == .denied)
  }

#if DEBUG
  @Test func diagnosticDescriptionReflectsRecordPermission() {
    #expect(makeResolver(recordPermission: .granted).diagnosticDescription() == "Granted")
    #expect(makeResolver(recordPermission: .undetermined).diagnosticDescription() == "Undetermined")
    #expect(makeResolver(recordPermission: .denied).diagnosticDescription() == "Denied")
  }
#endif

  private func makeResolver(
    recordPermission: AVAudioApplication.recordPermission
  ) -> MicrophonePermissionResolver {
    MicrophonePermissionResolver(
      recordPermission: { recordPermission },
      requestRecordPermission: { false }
    )
  }

}
