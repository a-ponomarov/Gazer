
#if DEBUG
import Foundation
import Testing
@testable import Gazer

@MainActor
struct UITestOverrideActionCoordinatorTests {

  @Test func microphoneDeniedOverrideShowsMicrophonePermissionError() async {
    var didShowMicrophonePermissionError = false
    let coordinator = makeCoordinator(
      showMicrophonePermissionError: { didShowMicrophonePermissionError = true }
    )

    _ = await coordinator.apply(
      overrides: UITestOverrides(launchArguments: ["-uiTestMicDenied"]),
      seededJournalID: nil,
      didOpenSeededJournal: false
    )

    #expect(didShowMicrophonePermissionError)
  }

  @Test func seededJournalOpensSavedJournalWhenNotOpenedYet() async {
    let journalID = UUID()
    var openedJournalIDs: [UUID] = []
    let coordinator = makeCoordinator(
      openSavedJournal: { openedJournalIDs.append($0) }
    )

    let didOpenSeededJournal = await coordinator.apply(
      overrides: .disabled,
      seededJournalID: journalID,
      didOpenSeededJournal: false
    )

    #expect(didOpenSeededJournal)
    #expect(openedJournalIDs == [journalID])
  }

  @Test func seededJournalDoesNotOpenTwice() async {
    let journalID = UUID()
    var openedJournalIDs: [UUID] = []
    let coordinator = makeCoordinator(
      openSavedJournal: { openedJournalIDs.append($0) }
    )

    let didOpenSeededJournal = await coordinator.apply(
      overrides: .disabled,
      seededJournalID: journalID,
      didOpenSeededJournal: true
    )

    #expect(didOpenSeededJournal)
    #expect(openedJournalIDs.isEmpty)
  }

  @Test func disabledOverridesWithoutSeedKeepStateUnchanged() async {
    var didShowMicrophonePermissionError = false
    var didOpen = false
    let coordinator = makeCoordinator(
      showMicrophonePermissionError: { didShowMicrophonePermissionError = true },
      openSavedJournal: { _ in didOpen = true }
    )

    let didOpenSeededJournal = await coordinator.apply(
      overrides: .disabled,
      seededJournalID: nil,
      didOpenSeededJournal: false
    )

    #expect(!didOpenSeededJournal)
    #expect(!didShowMicrophonePermissionError)
    #expect(!didOpen)
  }

  private func makeCoordinator(
    showMicrophonePermissionError: @escaping () -> Void = {},
    openSavedJournal: @escaping (UUID) -> Void = { _ in }
  ) -> UITestOverrideActionCoordinator {
    UITestOverrideActionCoordinator(
      showMicrophonePermissionError: showMicrophonePermissionError,
      openSavedJournal: openSavedJournal
    )
  }

}
#endif
