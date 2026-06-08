
import Foundation

@MainActor
struct JournalReadService: JournalListing, JournalFetching {

  init(store: any JournalPersistenceReading) {
    self.store = store
  }

  func fetchJournals() throws -> [GazerSchemaV1.Journal] {
    try store.fetchJournals().sorted { firstJournal, secondJournal in
      firstJournal.createdAt > secondJournal.createdAt
    }
  }

  func fetchJournal(id: UUID) throws -> GazerSchemaV1.Journal? {
    try store.fetchJournals().first { journal in
      journal.id == id
    }
  }

  private let store: any JournalPersistenceReading

}
