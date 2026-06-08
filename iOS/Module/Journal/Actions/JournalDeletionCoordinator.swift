
import Foundation
import OSLog

enum JournalDeletionOutcome: Equatable {
  case deleted
  case deferredCleanup
  case failed(String)
}

@MainActor
struct JournalDeletionCoordinator {

  init(makeJournalDeleter: @escaping @MainActor () -> any JournalDeleting) {
    self.makeJournalDeleter = makeJournalDeleter
  }

  func delete(_ journal: GazerSchemaV1.Journal) -> JournalDeletionOutcome {
    do {
      switch try makeJournalDeleter().deleteJournal(journal) {
      case .deleted:
        return .deleted
      case .deletedWithDeferredVideoCleanup:
        return .deferredCleanup
      }
    } catch {
      AppLog.persistence.error(
        "Failed to delete journal: \(error.localizedDescription, privacy: .public)"
      )
      return .failed(error.localizedDescription)
    }
  }

  private let makeJournalDeleter: @MainActor () -> any JournalDeleting

}
