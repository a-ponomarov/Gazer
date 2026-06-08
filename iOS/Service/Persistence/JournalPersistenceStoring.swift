
import Foundation

@MainActor
protocol JournalPersistenceReading: AnyObject {

  func fetchJournals() throws -> [GazerSchemaV1.Journal]

}

@MainActor
protocol JournalPersistenceWriting: AnyObject {

  func insert(_ journal: GazerSchemaV1.Journal)
  func delete(_ journal: GazerSchemaV1.Journal)

}

@MainActor
protocol JournalPersistenceCommitting: AnyObject {

  func save() throws

}

@MainActor
protocol JournalPersistenceRollingBack: AnyObject {

  func rollback()

}

@MainActor
protocol JournalPersistenceStoring:
  JournalPersistenceReading,
  JournalPersistenceWriting,
  JournalPersistenceCommitting,
  JournalPersistenceRollingBack {

}
