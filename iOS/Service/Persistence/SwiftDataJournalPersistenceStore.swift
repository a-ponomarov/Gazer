
import Foundation
import SwiftData

@MainActor
final class SwiftDataJournalPersistenceStore: JournalPersistenceStoring {

  private let modelContext: ModelContext

  init(modelContext: ModelContext) {
    self.modelContext = modelContext
  }

  func insert(_ journal: GazerSchemaV1.Journal) {
    modelContext.insert(journal)
  }

  func delete(_ journal: GazerSchemaV1.Journal) {
    modelContext.delete(journal)
  }

  func save() throws {
    try modelContext.save()
  }

  func rollback() {
    modelContext.rollback()
  }

  func fetchJournals() throws -> [GazerSchemaV1.Journal] {
    try modelContext.fetch(FetchDescriptor<GazerSchemaV1.Journal>())
  }

}
