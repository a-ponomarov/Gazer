
import Foundation
import SwiftData

@MainActor
protocol JournalSaving {

  func saveJournal(
    duration: TimeInterval,
    videoURL: URL,
    transcript: String,
    thumbnailData: Data?,
    eyeCueSamples: [EyeCueSample],
    speechCueSamples: [SpeechCueSample],
    analysisStatus: GazerSchemaV1.AnalysisStatus,
    analysisFailureReason: RepresentationalSystemAnalysisError?
  ) throws -> GazerSchemaV1.Journal

}

@MainActor
protocol JournalListing {

  func fetchJournals() throws -> [GazerSchemaV1.Journal]

}

@MainActor
protocol JournalFetching {

  func fetchJournal(id: UUID) throws -> GazerSchemaV1.Journal?

}

@MainActor
protocol JournalAnalysisUpdating {

  func updateAnalysis(
    for journal: GazerSchemaV1.Journal,
    status: GazerSchemaV1.AnalysisStatus,
    failureReason: RepresentationalSystemAnalysisError?,
    speechCueSamples: [SpeechCueSample]
  ) throws

}

@MainActor
protocol JournalDeleting {

  func deleteJournal(_ journal: GazerSchemaV1.Journal) throws -> JournalDeleteResult

}

@MainActor
protocol JournalCleaning {

  func cleanupOrphanVideos() throws

}

enum JournalDeleteResult: Equatable {
  case deleted
  case deletedWithDeferredVideoCleanup(URL)
}

@MainActor
struct JournalPersistenceService: JournalSaving, JournalListing, JournalFetching, JournalAnalysisUpdating, JournalDeleting, JournalCleaning {

  init(
    modelContext: ModelContext,
    fileManager: FileManager = .default,
    documentsURL: URL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
  ) {
    self.init(
      store: SwiftDataJournalPersistenceStore(modelContext: modelContext),
      fileManager: fileManager,
      documentsURL: documentsURL
    )
  }

  init(
    store: any JournalPersistenceStoring,
    fileManager: FileManager = .default,
    documentsURL: URL = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
  ) {
    self.journalSaver = JournalSaveService(
      store: store,
      fileManager: fileManager
    )
    self.journalReader = JournalReadService(store: store)
    self.analysisUpdater = JournalAnalysisUpdateService(store: store)
    self.journalCleaner = JournalCleanupService(
      store: store,
      fileManager: fileManager,
      documentsURL: documentsURL
    )
    self.journalDeleter = JournalDeleteService(
      store: store,
      fileManager: fileManager,
      documentsURL: documentsURL
    )
  }

  func saveJournal(
    duration: TimeInterval,
    videoURL: URL,
    transcript: String,
    thumbnailData: Data?,
    eyeCueSamples: [EyeCueSample],
    speechCueSamples: [SpeechCueSample],
    analysisStatus: GazerSchemaV1.AnalysisStatus,
    analysisFailureReason: RepresentationalSystemAnalysisError?
  ) throws -> GazerSchemaV1.Journal {
    try journalSaver.saveJournal(
      duration: duration,
      videoURL: videoURL,
      transcript: transcript,
      thumbnailData: thumbnailData,
      eyeCueSamples: eyeCueSamples,
      speechCueSamples: speechCueSamples,
      analysisStatus: analysisStatus,
      analysisFailureReason: analysisFailureReason
    )
  }

  func updateAnalysis(
    for journal: GazerSchemaV1.Journal,
    status: GazerSchemaV1.AnalysisStatus,
    failureReason: RepresentationalSystemAnalysisError?,
    speechCueSamples: [SpeechCueSample]
  ) throws {
    try analysisUpdater.updateAnalysis(
      for: journal,
      status: status,
      failureReason: failureReason,
      speechCueSamples: speechCueSamples
    )
  }

  func fetchJournals() throws -> [GazerSchemaV1.Journal] {
    try journalReader.fetchJournals()
  }

  func fetchJournal(id: UUID) throws -> GazerSchemaV1.Journal? {
    try journalReader.fetchJournal(id: id)
  }

  func cleanupOrphanVideos() throws {
    try journalCleaner.cleanupOrphanVideos()
  }

  func deleteJournal(_ journal: GazerSchemaV1.Journal) throws -> JournalDeleteResult {
    try journalDeleter.deleteJournal(journal)
  }

  private let journalSaver: any JournalSaving
  private let journalReader: any JournalListing & JournalFetching
  private let analysisUpdater: any JournalAnalysisUpdating
  private let journalCleaner: any JournalCleaning
  private let journalDeleter: any JournalDeleting

}
