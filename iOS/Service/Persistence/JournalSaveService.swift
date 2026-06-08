
import Foundation
import OSLog

@MainActor
struct JournalSaveService: JournalSaving {

  init(
    store: any JournalPersistenceWriting & JournalPersistenceCommitting & JournalPersistenceRollingBack,
    fileManager: FileManager
  ) {
    self.store = store
    self.fileManager = fileManager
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
    let journal = GazerSchemaV1.Journal(
      duration: duration,
      videoFilename: videoURL.lastPathComponent,
      transcript: transcript,
      thumbnailData: thumbnailData,
      eyeCueSamplesData: eyeCueSamples.encodedData,
      speechCueSamplesData: speechCueSamples.encodedData,
      analysisStatus: analysisStatus,
      analysisFailureReason: analysisFailureReason
    )

    store.insert(journal)

    do {
      try store.save()
      return journal
    } catch {
      store.delete(journal)
      store.rollback()
      do {
        try fileManager.removeItem(at: videoURL)
      } catch {
        AppLog.persistence.warning("Failed to remove video after journal save rollback: \(error.localizedDescription, privacy: .public)")
      }
      throw error
    }
  }

  private let store: any JournalPersistenceWriting & JournalPersistenceCommitting & JournalPersistenceRollingBack
  private let fileManager: FileManager

}
