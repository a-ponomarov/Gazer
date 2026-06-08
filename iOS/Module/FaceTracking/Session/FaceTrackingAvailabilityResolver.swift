
import ARKit
import AVFoundation
import Foundation

enum FaceTrackingAvailability: Equatable {

  case checking
  case available
  case cameraDenied
  case cameraRestricted
  case arFaceTrackingUnsupported

  var title: String {
    switch self {
    case .checking:
      String.checkingFaceTracking
    case .available:
      String.empty
    case .cameraDenied:
      String.cameraPermissionRequiredTitle
    case .cameraRestricted:
      String.cameraPermissionRestrictedTitle
    case .arFaceTrackingUnsupported:
      String.faceTrackingUnsupportedTitle
    }
  }

  var message: String {
    switch self {
    case .checking:
      String.checkingFaceTrackingMessage
    case .available:
      String.empty
    case .cameraDenied:
      String.cameraPermissionRequiredMessage
    case .cameraRestricted:
      String.cameraPermissionRestrictedMessage
    case .arFaceTrackingUnsupported:
      String.faceTrackingUnsupportedMessage
    }
  }

  var systemImageName: String {
    switch self {
    case .checking:
      "camera.viewfinder"
    case .available:
      "faceid"
    case .cameraDenied, .cameraRestricted:
      "camera.badge.ellipsis"
    case .arFaceTrackingUnsupported:
      "face.dashed"
    }
  }

#if DEBUG
  var diagnosticDescription: String {
    switch self {
    case .checking:
      String.checking
    case .available:
      String.available
    case .cameraDenied:
      String.diagnosticsCameraDenied
    case .cameraRestricted:
      String.diagnosticsCameraRestricted
    case .arFaceTrackingUnsupported:
      String.diagnosticsARFaceTrackingUnsupported
    }
  }
#endif

}

struct FaceTrackingAvailabilityResolver {

  init(
    isFaceTrackingSupported: @escaping () -> Bool = { ARFaceTrackingConfiguration.isSupported },
    cameraAuthorizationStatus: @escaping () -> AVAuthorizationStatus = {
      AVCaptureDevice.authorizationStatus(for: .video)
    },
    requestCameraAccess: @escaping () async -> Bool = {
      await AVCaptureDevice.requestAccess(for: .video)
    }
  ) {
    self.isFaceTrackingSupported = isFaceTrackingSupported
    self.cameraAuthorizationStatus = cameraAuthorizationStatus
    self.requestCameraAccess = requestCameraAccess
  }

  func resolve() async -> FaceTrackingAvailability {
    guard isFaceTrackingSupported() else {
      return .arFaceTrackingUnsupported
    }

    switch cameraAuthorizationStatus() {
    case .authorized:
      return .available
    case .notDetermined:
      return await requestCameraAccess() ? .available : .cameraDenied
    case .denied:
      return .cameraDenied
    case .restricted:
      return .cameraRestricted
    @unknown default:
      return .cameraDenied
    }
  }

#if DEBUG
  func resolve(uiTestOverrides: UITestOverrides) async -> FaceTrackingAvailability {
    if let overriddenAvailability = Self.availability(for: uiTestOverrides) {
      return overriddenAvailability
    }

    return await resolve()
  }

  static func availability(for uiTestOverrides: UITestOverrides) -> FaceTrackingAvailability? {
    if uiTestOverrides.unsupportedDevice {
      return .arFaceTrackingUnsupported
    }

    if uiTestOverrides.cameraDenied {
      return .cameraDenied
    }

    if uiTestOverrides.microphoneDenied {
      return .available
    }

    if uiTestOverrides.seedsJournal {
      return .arFaceTrackingUnsupported
    }

    return nil
  }
#endif

  private let isFaceTrackingSupported: () -> Bool
  private let cameraAuthorizationStatus: () -> AVAuthorizationStatus
  private let requestCameraAccess: () async -> Bool

}
