
import Foundation
import SwiftUI

@MainActor
struct FaceTrackingActionHandler {

  init(
    lifecycleCoordinator: FaceTrackingLifecycleCoordinator = FaceTrackingLifecycleCoordinator(),
    availabilityResolver: FaceTrackingAvailabilityResolver = FaceTrackingAvailabilityResolver(),
    canStartRecording: @escaping () -> Bool,
    requestMicrophonePermission: @escaping () async -> MicrophonePermissionResult,
    showMicrophonePermissionError: @escaping (String?) -> Void,
    prepareSpeechRecognition: @escaping () async -> Void,
    startWriting: @escaping () -> Void,
    persistJournalIfNeeded: @escaping (URL) async -> UUID?,
    openSavedJournal: @escaping (UUID) -> Void,
    resetSessionState: @escaping () -> Void,
    interruptWriting: @escaping (RecordingInterruptionReason) -> Void
  ) {
    self.lifecycleCoordinator = lifecycleCoordinator
    self.availabilityResolver = availabilityResolver
    self.canStartRecording = canStartRecording
    self.requestMicrophonePermission = requestMicrophonePermission
    self.showMicrophonePermissionError = showMicrophonePermissionError
    self.prepareSpeechRecognition = prepareSpeechRecognition
    self.startWriting = startWriting
    self.persistJournalIfNeeded = persistJournalIfNeeded
    self.openSavedJournal = openSavedJournal
    self.resetSessionState = resetSessionState
    self.interruptWriting = interruptWriting
  }

  func handleScenePhaseChange(_ scenePhase: ScenePhase) {
    guard let reason = lifecycleCoordinator.interruptionReason(for: scenePhase) else {
      return
    }

    interruptWriting(reason)
  }

  func startRecordingIfAllowed() async {
    let recordingStartCoordinator = RecordingStartCoordinator(
      canStartRecording: canStartRecording,
      requestMicrophonePermission: requestMicrophonePermission,
      showMicrophonePermissionError: showMicrophonePermissionError,
      prepareSpeechRecognition: prepareSpeechRecognition,
      startWriting: startWriting
    )

    await recordingStartCoordinator.startIfAllowed()
  }

  func handleRecordingStateChange(_ recordingState: RecordingState) async {
    let recordingStateChangeCoordinator = RecordingStateChangeCoordinator(
      persistJournalIfNeeded: persistJournalIfNeeded,
      openSavedJournal: openSavedJournal,
      resetSessionState: resetSessionState
    )

    await recordingStateChangeCoordinator.handle(recordingState)
  }

#if DEBUG
  func refreshFaceTrackingAvailability(
    uiTestOverrides: UITestOverrides
  ) async -> FaceTrackingAvailability {
    await availabilityResolver.resolve(uiTestOverrides: uiTestOverrides)
  }

  func applyUITestOverridesIfNeeded(
    overrides: UITestOverrides,
    seededJournalID: UUID?,
    didOpenSeededJournal: Bool
  ) async -> Bool {
    let uiTestOverrideActionCoordinator = UITestOverrideActionCoordinator(
      showMicrophonePermissionError: {
        showMicrophonePermissionError(String.microphonePermissionRequiredMessage)
      },
      openSavedJournal: openSavedJournal
    )

    return await uiTestOverrideActionCoordinator.apply(
      overrides: overrides,
      seededJournalID: seededJournalID,
      didOpenSeededJournal: didOpenSeededJournal
    )
  }
#else
  func refreshFaceTrackingAvailability() async -> FaceTrackingAvailability {
    await availabilityResolver.resolve()
  }
#endif

  private let lifecycleCoordinator: FaceTrackingLifecycleCoordinator
  private let availabilityResolver: FaceTrackingAvailabilityResolver
  private let canStartRecording: () -> Bool
  private let requestMicrophonePermission: () async -> MicrophonePermissionResult
  private let showMicrophonePermissionError: (String?) -> Void
  private let prepareSpeechRecognition: () async -> Void
  private let startWriting: () -> Void
  private let persistJournalIfNeeded: (URL) async -> UUID?
  private let openSavedJournal: (UUID) -> Void
  private let resetSessionState: () -> Void
  private let interruptWriting: (RecordingInterruptionReason) -> Void

}
