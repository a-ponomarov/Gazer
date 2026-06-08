
import Foundation
import Observation
import OSLog

@MainActor
@Observable
final class JournalViewModel {

  private(set) var journals: [GazerSchemaV1.Journal] = []
  private(set) var loadError: String?

  func loadJournals(journalLister: any JournalListing) {
    do {
      journals = try journalLister.fetchJournals()
      loadError = nil
    } catch {
      journals = []
      loadError = error.localizedDescription
      AppLog.persistence.error("Failed to load journals: \(error.localizedDescription, privacy: .public)")
    }
  }

}
