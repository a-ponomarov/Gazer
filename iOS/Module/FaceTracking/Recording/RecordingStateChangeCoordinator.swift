
import Foundation

@MainActor
struct RecordingStateChangeCoordinator {

  init(
    persistJournalIfNeeded: @escaping (URL) async -> UUID?,
    openSavedJournal: @escaping (UUID) -> Void,
    resetSessionState: @escaping () -> Void
  ) {
    self.persistJournalIfNeeded = persistJournalIfNeeded
    self.openSavedJournal = openSavedJournal
    self.resetSessionState = resetSessionState
  }

  func handle(_ recordingState: RecordingState) async {
    switch recordingState {
    case let .completed(videoURL):
      if let journalID = await persistJournalIfNeeded(videoURL) {
        openSavedJournal(journalID)
      }

      resetSessionState()
    case let .interrupted(_, partialVideoURL):
      guard let partialVideoURL else {
        return
      }

      _ = await persistJournalIfNeeded(partialVideoURL)
    default:
      break
    }
  }

  private let persistJournalIfNeeded: (URL) async -> UUID?
  private let openSavedJournal: (UUID) -> Void
  private let resetSessionState: () -> Void

}
