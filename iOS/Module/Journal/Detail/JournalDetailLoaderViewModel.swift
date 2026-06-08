
import Foundation
import Observation
import OSLog

@MainActor
@Observable
final class JournalDetailLoaderViewModel {

  private(set) var journal: GazerSchemaV1.Journal?
  private(set) var hasLoaded = false
  private(set) var loadError: String?

  func loadJournal(
    id: UUID,
    journalFetcher: any JournalFetching
  ) {
    do {
      journal = try journalFetcher.fetchJournal(id: id)
      loadError = nil
    } catch {
      journal = nil
      loadError = error.localizedDescription
      AppLog.persistence.error("Failed to load journal: \(error.localizedDescription, privacy: .public)")
    }

    hasLoaded = true
  }

}
