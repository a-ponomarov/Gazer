
import Foundation

@MainActor
struct JournalAnalysisUpdateService: JournalAnalysisUpdating {

  init(store: any JournalPersistenceCommitting & JournalPersistenceRollingBack) {
    self.store = store
  }

  func updateAnalysis(
    for journal: GazerSchemaV1.Journal,
    status: GazerSchemaV1.AnalysisStatus,
    failureReason: RepresentationalSystemAnalysisError?,
    speechCueSamples: [SpeechCueSample]
  ) throws {
    journal.updateAnalysis(status: status, failureReason: failureReason)
    journal.speechCueSamplesData = speechCueSamples.encodedData

    do {
      try store.save()
    } catch {
      store.rollback()
      throw error
    }
  }

  private let store: any JournalPersistenceCommitting & JournalPersistenceRollingBack

}
