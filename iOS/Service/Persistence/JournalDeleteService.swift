
import Foundation
import OSLog

@MainActor
struct JournalDeleteService: JournalDeleting {

  init(
    store: any JournalPersistenceWriting & JournalPersistenceCommitting & JournalPersistenceRollingBack,
    fileManager: FileManager,
    documentsURL: URL
  ) {
    self.store = store
    self.fileManager = fileManager
    self.documentsURL = documentsURL
  }

  func deleteJournal(_ journal: GazerSchemaV1.Journal) throws -> JournalDeleteResult {
    let videoURL = documentsURL.appendingPathComponent(journal.videoFilename)
    store.delete(journal)

    do {
      try store.save()
      do {
        try fileManager.removeItem(at: videoURL)
        return .deleted
      } catch {
        AppLog.persistence.warning("Journal deleted but video file cleanup failed: \(error.localizedDescription, privacy: .public)")
        return .deletedWithDeferredVideoCleanup(videoURL)
      }
    } catch {
      store.rollback()
      throw error
    }
  }

  private let store: any JournalPersistenceWriting & JournalPersistenceCommitting & JournalPersistenceRollingBack
  private let fileManager: FileManager
  private let documentsURL: URL

}
