
import Testing
@testable import Gazer

@MainActor
struct RecordingStartCoordinatorTests {

  @Test func unavailableFaceTrackingSkipsPermissionAndRecordingStart() async {
    var didRequestPermission = false
    var didPrepareSpeechRecognition = false
    var didStartWriting = false
    let coordinator = RecordingStartCoordinator(
      canStartRecording: { false },
      requestMicrophonePermission: {
        didRequestPermission = true
        return .granted
      },
      showMicrophonePermissionError: { _ in },
      prepareSpeechRecognition: {
        didPrepareSpeechRecognition = true
      },
      startWriting: {
        didStartWriting = true
      }
    )

    await coordinator.startIfAllowed()

    #expect(!didRequestPermission)
    #expect(!didPrepareSpeechRecognition)
    #expect(!didStartWriting)
  }

  @Test func deniedMicrophonePermissionReportsErrorAndSkipsRecordingStart() async {
    var microphonePermissionError: String?
    var didPrepareSpeechRecognition = false
    var didStartWriting = false
    let coordinator = RecordingStartCoordinator(
      canStartRecording: { true },
      requestMicrophonePermission: { .denied },
      showMicrophonePermissionError: { errorMessage in
        microphonePermissionError = errorMessage
      },
      prepareSpeechRecognition: {
        didPrepareSpeechRecognition = true
      },
      startWriting: {
        didStartWriting = true
      }
    )

    await coordinator.startIfAllowed()

    #expect(microphonePermissionError == String.microphonePermissionRequiredMessage)
    #expect(!didPrepareSpeechRecognition)
    #expect(!didStartWriting)
  }

  @Test func grantedMicrophonePermissionPreparesSpeechAndStartsRecording() async {
    var microphonePermissionError = "Previous error"
    var didPrepareSpeechRecognition = false
    var didStartWriting = false
    let coordinator = RecordingStartCoordinator(
      canStartRecording: { true },
      requestMicrophonePermission: { .granted },
      showMicrophonePermissionError: { errorMessage in
        microphonePermissionError = errorMessage ?? ""
      },
      prepareSpeechRecognition: {
        didPrepareSpeechRecognition = true
      },
      startWriting: {
        didStartWriting = true
      }
    )

    await coordinator.startIfAllowed()

    #expect(microphonePermissionError.isEmpty)
    #expect(didPrepareSpeechRecognition)
    #expect(didStartWriting)
  }

}
