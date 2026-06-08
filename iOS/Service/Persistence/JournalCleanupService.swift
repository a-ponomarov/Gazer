
import Foundation

@MainActor
struct JournalCleanupService: JournalCleaning {

  init(
    store: any JournalPersistenceReading,
    fileManager: FileManager,
    documentsURL: URL
  ) {
    self.store = store
    self.fileManager = fileManager
    self.documentsURL = documentsURL
  }

  func cleanupOrphanVideos() throws {
    let referencedFilenames = Set(try store.fetchJournals().map(\.videoFilename))
    let fileURLs = try fileManager.contentsOfDirectory(
      at: documentsURL,
      includingPropertiesForKeys: nil,
      options: [.skipsHiddenFiles]
    )

    for fileURL in fileURLs where fileURL.pathExtension.lowercased() == "mov" {
      guard !referencedFilenames.contains(fileURL.lastPathComponent) else {
        continue
      }

      try fileManager.removeItem(at: fileURL)
    }
  }

  private let store: any JournalPersistenceReading
  private let fileManager: FileManager
  private let documentsURL: URL

}
