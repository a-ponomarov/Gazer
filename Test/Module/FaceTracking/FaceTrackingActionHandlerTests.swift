
import Foundation
import SwiftUI
import Testing
@testable import Gazer

@MainActor
struct FaceTrackingActionHandlerTests {

  @Test func startRecordingWhenAllowedPreparesSpeechAndStartsWriting() async {
    var microphonePermissionError = "Previous error"
    var didPrepareSpeechRecognition = false
    var didStartWriting = false
    let handler = makeHandler(
      requestMicrophonePermission: { .granted },
      showMicrophonePermissionError: { microphonePermissionError = $0 ?? "" },
      prepareSpeechRecognition: { didPrepareSpeechRecognition = true },
      startWriting: { didStartWriting = true }
    )

    await handler.startRecordingIfAllowed()

    #expect(microphonePermissionError.isEmpty)
    #expect(didPrepareSpeechRecognition)
    #expect(didStartWriting)
  }

  @Test func backgroundScenePhaseInterruptsWriting() {
    var interruptionReason: RecordingInterruptionReason?
    let handler = makeHandler(
      interruptWriting: { interruptionReason = $0 }
    )

    handler.handleScenePhaseChange(.background)

    #expect(interruptionReason == .sceneWasBackgrounded)
  }

  @Test func inactiveScenePhaseDoesNotInterruptWriting() {
    var interruptionReason: RecordingInterruptionReason?
    let handler = makeHandler(
      interruptWriting: { interruptionReason = $0 }
    )

    handler.handleScenePhaseChange(.inactive)

    #expect(interruptionReason == nil)
  }

  @Test func completedRecordingPersistsOpensJournalAndResetsSession() async {
    let videoURL = URL(fileURLWithPath: "/tmp/recording.mov")
    let journalID = UUID()
    var persistedVideoURLs: [URL] = []
    var openedJournalIDs: [UUID] = []
    var didResetSessionState = false
    let handler = makeHandler(
      persistJournalIfNeeded: { url in
        persistedVideoURLs.append(url)
        return journalID
      },
      openSavedJournal: { openedJournalIDs.append($0) },
      resetSessionState: { didResetSessionState = true }
    )

    await handler.handleRecordingStateChange(.completed(videoURL))

    #expect(persistedVideoURLs == [videoURL])
    #expect(openedJournalIDs == [journalID])
    #expect(didResetSessionState)
  }

#if DEBUG
  @Test func uiTestOverridesShowMicrophoneErrorAndOpenSeededJournalOnce() async {
    let seededJournalID = UUID()
    var microphonePermissionError: String?
    var openedJournalIDs: [UUID] = []
    let handler = makeHandler(
      showMicrophonePermissionError: { microphonePermissionError = $0 },
      openSavedJournal: { openedJournalIDs.append($0) }
    )

    let didOpenSeededJournal = await handler.applyUITestOverridesIfNeeded(
      overrides: UITestOverrides(launchArguments: ["-uiTestMicDenied"]),
      seededJournalID: seededJournalID,
      didOpenSeededJournal: false
    )
    let didOpenSeededJournalAgain = await handler.applyUITestOverridesIfNeeded(
      overrides: UITestOverrides(launchArguments: []),
      seededJournalID: seededJournalID,
      didOpenSeededJournal: didOpenSeededJournal
    )

    #expect(microphonePermissionError == String.microphonePermissionRequiredMessage)
    #expect(openedJournalIDs == [seededJournalID])
    #expect(didOpenSeededJournal)
    #expect(didOpenSeededJournalAgain)
  }
#endif

  private func makeHandler(
    canStartRecording: @escaping () -> Bool = { true },
    requestMicrophonePermission: @escaping () async -> MicrophonePermissionResult = { .granted },
    showMicrophonePermissionError: @escaping (String?) -> Void = { _ in },
    prepareSpeechRecognition: @escaping () async -> Void = {},
    startWriting: @escaping () -> Void = {},
    persistJournalIfNeeded: @escaping (URL) async -> UUID? = { _ in nil },
    openSavedJournal: @escaping (UUID) -> Void = { _ in },
    resetSessionState: @escaping () -> Void = {},
    interruptWriting: @escaping (RecordingInterruptionReason) -> Void = { _ in }
  ) -> FaceTrackingActionHandler {
    FaceTrackingActionHandler(
      canStartRecording: canStartRecording,
      requestMicrophonePermission: requestMicrophonePermission,
      showMicrophonePermissionError: showMicrophonePermissionError,
      prepareSpeechRecognition: prepareSpeechRecognition,
      startWriting: startWriting,
      persistJournalIfNeeded: persistJournalIfNeeded,
      openSavedJournal: openSavedJournal,
      resetSessionState: resetSessionState,
      interruptWriting: interruptWriting
    )
  }

}
