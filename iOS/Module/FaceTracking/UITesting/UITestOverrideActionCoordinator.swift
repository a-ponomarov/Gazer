
#if DEBUG
import Foundation

@MainActor
struct UITestOverrideActionCoordinator {

  init(
    showMicrophonePermissionError: @escaping () -> Void,
    openSavedJournal: @escaping (UUID) -> Void
  ) {
    self.showMicrophonePermissionError = showMicrophonePermissionError
    self.openSavedJournal = openSavedJournal
  }

  func apply(
    overrides: UITestOverrides,
    seededJournalID: UUID?,
    didOpenSeededJournal: Bool
  ) async -> Bool {
    if overrides.microphoneDenied {
      showMicrophonePermissionError()
    }

    if let seededJournalID, !didOpenSeededJournal {
      openSavedJournal(seededJournalID)
      return true
    }

    return didOpenSeededJournal
  }

  private let showMicrophonePermissionError: () -> Void
  private let openSavedJournal: (UUID) -> Void

}
#endif
