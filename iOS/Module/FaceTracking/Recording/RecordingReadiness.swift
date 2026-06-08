
import Foundation

enum MicrophonePermissionState: Equatable {

  case checking
  case granted
  case undetermined
  case denied

  var canAttemptRecording: Bool {
    switch self {
    case .granted, .undetermined:
      true
    case .checking, .denied:
      false
    }
  }

#if DEBUG
  var diagnosticDescription: String {
    switch self {
    case .checking:
      String.checking
    case .granted:
      String.diagnosticsGranted
    case .undetermined:
      String.diagnosticsUndetermined
    case .denied:
      String.denied
    }
  }
#endif

}

enum RecordingSettingsDestination: Equatable {
  case app
  case system
}

struct RecordingReadiness: Equatable {

  let faceTrackingAvailability: FaceTrackingAvailability
  let microphonePermissionState: MicrophonePermissionState
  let foundationModelsAvailabilityError: RepresentationalSystemAnalysisError?

  init(
    faceTrackingAvailability: FaceTrackingAvailability,
    microphonePermissionState: MicrophonePermissionState,
    foundationModelsAvailabilityError: RepresentationalSystemAnalysisError? = nil
  ) {
    self.faceTrackingAvailability = faceTrackingAvailability
    self.microphonePermissionState = microphonePermissionState
    self.foundationModelsAvailabilityError = foundationModelsAvailabilityError
  }

  var isRecordingInterfaceAvailable: Bool {
    faceTrackingAvailability == .available
      && microphonePermissionState != .denied
      && foundationModelsAvailabilityError == nil
  }

  var canAttemptRecording: Bool {
    faceTrackingAvailability == .available
      && microphonePermissionState.canAttemptRecording
      && foundationModelsAvailabilityError == nil
  }

  var unavailableTitle: String {
    if microphonePermissionState == .denied && faceTrackingAvailability == .available {
      return String.microphonePermissionRequiredTitle
    }

    if foundationModelsAvailabilityError != nil && faceTrackingAvailability == .available {
      return String.speechPatternsUnavailable
    }

    return faceTrackingAvailability.title
  }

  var unavailableMessage: String {
    if microphonePermissionState == .denied && faceTrackingAvailability == .available {
      return String.microphonePermissionRequiredMessage
    }

    if let foundationModelsAvailabilityError, faceTrackingAvailability == .available {
      return foundationModelsAvailabilityError.message
    }

    return faceTrackingAvailability.message
  }

  var unavailableSystemImageName: String {
    if microphonePermissionState == .denied && faceTrackingAvailability == .available {
      return "mic.badge.xmark"
    }

    if foundationModelsAvailabilityError != nil && faceTrackingAvailability == .available {
      return "sparkles"
    }

    return faceTrackingAvailability.systemImageName
  }

  var showsSettingsButton: Bool {
    settingsDestination != nil
  }

  var settingsDestination: RecordingSettingsDestination? {
    if faceTrackingAvailability == .available
      && foundationModelsAvailabilityError == .appleIntelligenceNotEnabled {
      return .system
    }

    if faceTrackingAvailability == .cameraDenied
      || (faceTrackingAvailability == .available && microphonePermissionState == .denied) {
      return .app
    }

    return nil
  }

}
