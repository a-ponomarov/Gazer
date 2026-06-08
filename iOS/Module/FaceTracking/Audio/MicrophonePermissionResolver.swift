
import AVFAudio
import Foundation

struct MicrophonePermissionResult: Equatable {

  let isGranted: Bool
  let errorMessage: String?

  static let granted = MicrophonePermissionResult(isGranted: true, errorMessage: nil)
  static let denied = MicrophonePermissionResult(
    isGranted: false,
    errorMessage: String.microphonePermissionRequiredMessage
  )

}

struct MicrophonePermissionResolver {

  init(
    recordPermission: @escaping () -> AVAudioApplication.recordPermission = {
      AVAudioApplication.shared.recordPermission
    },
    requestRecordPermission: @escaping () async -> Bool = {
      await AVAudioApplication.requestRecordPermission()
    }
  ) {
    self.recordPermission = recordPermission
    self.requestRecordPermission = requestRecordPermission
  }

  func currentPermissionState() -> MicrophonePermissionState {
    switch recordPermission() {
    case .granted:
      .granted
    case .undetermined:
      .undetermined
    case .denied:
      .denied
    @unknown default:
      .denied
    }
  }

  func requestPermissionIfNeeded() async -> MicrophonePermissionResult {
    switch recordPermission() {
    case .granted:
      return .granted
    case .undetermined:
      return await requestRecordPermission() ? .granted : .denied
    case .denied:
      return .denied
    @unknown default:
      return .denied
    }
  }

#if DEBUG
  func diagnosticDescription() -> String {
    switch recordPermission() {
    case .granted:
      String.diagnosticsGranted
    case .undetermined:
      String.diagnosticsUndetermined
    case .denied:
      String.denied
    @unknown default:
      String.unknown
    }
  }
#endif

  private let recordPermission: () -> AVAudioApplication.recordPermission
  private let requestRecordPermission: () async -> Bool

}
