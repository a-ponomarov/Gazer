
import Foundation
import SwiftData
@testable import Gazer

@MainActor
struct PersistenceHarness {

  let modelContainer: ModelContainer
  let modelContext: ModelContext
  let documentsURL: URL
  let service: JournalPersistenceService
  let store: (any JournalPersistenceStoring)?
  let fileManager: FileManager

  init(
    store: (any JournalPersistenceStoring)? = nil,
    fileManager: FileManager = .default
  ) throws {
    let schema = Schema(GazerSchemaV1.models)
    let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
    let modelContainer = try ModelContainer(for: schema, configurations: [configuration])
    let modelContext = ModelContext(modelContainer)
    let documentsURL = FileManager.default.temporaryDirectory
      .appendingPathComponent("GazerPersistenceTests-\(UUID().uuidString)", isDirectory: true)

    try FileManager.default.createDirectory(
      at: documentsURL,
      withIntermediateDirectories: true
    )

    self.modelContainer = modelContainer
    self.modelContext = modelContext
    self.documentsURL = documentsURL
    self.store = store
    self.fileManager = fileManager

    if let store {
      self.service = JournalPersistenceService(
        store: store,
        fileManager: fileManager,
        documentsURL: documentsURL
      )
    } else {
      self.service = JournalPersistenceService(
        modelContext: modelContext,
        fileManager: fileManager,
        documentsURL: documentsURL
      )
    }
  }

  func fetchJournals() throws -> [GazerSchemaV1.Journal] {
    try modelContext.fetch(FetchDescriptor<GazerSchemaV1.Journal>())
  }

  func writeVideo(named filename: String) throws -> URL {
    try writeFile(named: filename, data: Data([0, 1, 2, 3]))
  }

  func writeFile(named filename: String, data: Data) throws -> URL {
    let fileURL = documentsURL.appendingPathComponent(filename)
    try data.write(to: fileURL)
    return fileURL
  }

  func fileExists(named filename: String) -> Bool {
    FileManager.default.fileExists(atPath: documentsURL.appendingPathComponent(filename).path)
  }

  func removeTemporaryDirectory() {
    try? FileManager.default.removeItem(at: documentsURL)
  }

}
