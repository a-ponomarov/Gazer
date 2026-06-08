
import Testing
@testable import Gazer

@MainActor
struct RecordingReadinessTests {

  @Test func availableFaceTrackingWithGrantedMicrophoneCanAttemptRecording() {
    let readiness = RecordingReadiness(
      faceTrackingAvailability: .available,
      microphonePermissionState: .granted
    )

    #expect(readiness.canAttemptRecording)
  }

  @Test func availableFaceTrackingWithUndeterminedMicrophoneCanAttemptRecording() {
    let readiness = RecordingReadiness(
      faceTrackingAvailability: .available,
      microphonePermissionState: .undetermined
    )

    #expect(readiness.canAttemptRecording)
  }

  @Test func deniedMicrophoneBlocksRecordingAttempt() {
    let readiness = RecordingReadiness(
      faceTrackingAvailability: .available,
      microphonePermissionState: .denied
    )

    #expect(!readiness.canAttemptRecording)
    #expect(!readiness.isRecordingInterfaceAvailable)
  }

  @Test func deniedMicrophoneProvidesUnavailablePresentation() {
    let readiness = RecordingReadiness(
      faceTrackingAvailability: .available,
      microphonePermissionState: .denied
    )

    #expect(readiness.unavailableTitle == String.microphonePermissionRequiredTitle)
    #expect(readiness.unavailableMessage == String.microphonePermissionRequiredMessage)
    #expect(readiness.unavailableSystemImageName == "mic.badge.xmark")
    #expect(readiness.showsSettingsButton)
    #expect(readiness.settingsDestination == .app)
  }

  @Test func unavailableFoundationModelsBlocksRecordingAttempt() {
    let readiness = RecordingReadiness(
      faceTrackingAvailability: .available,
      microphonePermissionState: .granted,
      foundationModelsAvailabilityError: .modelNotReady
    )

    #expect(!readiness.canAttemptRecording)
    #expect(!readiness.isRecordingInterfaceAvailable)
  }

  @Test func unavailableFoundationModelsProvidesUnavailablePresentation() {
    let readiness = RecordingReadiness(
      faceTrackingAvailability: .available,
      microphonePermissionState: .granted,
      foundationModelsAvailabilityError: .modelNotReady
    )

    #expect(readiness.unavailableTitle == String.speechPatternsUnavailable)
    #expect(readiness.unavailableMessage == String.speechPatternsModelNotReadyMessage)
    #expect(readiness.unavailableSystemImageName == "sparkles")
    #expect(!readiness.showsSettingsButton)
    #expect(readiness.settingsDestination == nil)
  }

  @Test func disabledAppleIntelligenceShowsSettingsButton() {
    let readiness = RecordingReadiness(
      faceTrackingAvailability: .available,
      microphonePermissionState: .granted,
      foundationModelsAvailabilityError: .appleIntelligenceNotEnabled
    )

    #expect(readiness.unavailableTitle == String.speechPatternsUnavailable)
    #expect(readiness.unavailableMessage == String.appleIntelligenceNotEnabledMessage)
    #expect(readiness.unavailableSystemImageName == "sparkles")
    #expect(readiness.showsSettingsButton)
    #expect(readiness.settingsDestination == .system)
  }

  @Test func unavailableFaceTrackingBlocksRecordingAttempt() {
    let readiness = RecordingReadiness(
      faceTrackingAvailability: .cameraDenied,
      microphonePermissionState: .granted
    )

    #expect(!readiness.canAttemptRecording)
    #expect(readiness.showsSettingsButton)
    #expect(readiness.settingsDestination == .app)
  }

}
