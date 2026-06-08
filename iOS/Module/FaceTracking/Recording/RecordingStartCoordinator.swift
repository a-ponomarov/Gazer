
import Foundation

@MainActor
struct RecordingStartCoordinator {

  init(
    canStartRecording: @escaping () -> Bool,
    requestMicrophonePermission: @escaping () async -> MicrophonePermissionResult,
    showMicrophonePermissionError: @escaping (String?) -> Void,
    prepareSpeechRecognition: @escaping () async -> Void,
    startWriting: @escaping () -> Void
  ) {
    self.canStartRecording = canStartRecording
    self.requestMicrophonePermission = requestMicrophonePermission
    self.showMicrophonePermissionError = showMicrophonePermissionError
    self.prepareSpeechRecognition = prepareSpeechRecognition
    self.startWriting = startWriting
  }

  func startIfAllowed() async {
    guard canStartRecording() else {
      return
    }

    let microphonePermission = await requestMicrophonePermission()
    showMicrophonePermissionError(microphonePermission.errorMessage)

    guard microphonePermission.isGranted else {
      return
    }

    await prepareSpeechRecognition()
    startWriting()
  }

  private let canStartRecording: () -> Bool
  private let requestMicrophonePermission: () async -> MicrophonePermissionResult
  private let showMicrophonePermissionError: (String?) -> Void
  private let prepareSpeechRecognition: () async -> Void
  private let startWriting: () -> Void

}
