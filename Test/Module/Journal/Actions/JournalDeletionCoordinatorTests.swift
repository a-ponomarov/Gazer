
import Foundation
import Testing
@testable import Gazer

@MainActor
struct JournalDeletionCoordinatorTests {

  @Test func deletedJournalReturnsDeletedOutcome() throws {
    let harness = try PersistenceHarness()
    defer { harness.removeTemporaryDirectory() }

    let videoURL = try harness.writeVideo(named: "delete-success.mov")
    let journal = try harness.service.saveJournal(
      duration: 1,
      videoURL: videoURL,
      transcript: "Delete",
      thumbnailData: nil,
      eyeCueSamples: [],
      speechCueSamples: [],
      analysisStatus: .pending,
      analysisFailureReason: nil
    )
    let coordinator = JournalDeletionCoordinator(makeJournalDeleter: { harness.service })

    let outcome = coordinator.delete(journal)

    #expect(outcome == .deleted)
    #expect(!harness.fileExists(named: "delete-success.mov"))
    #expect(try harness.fetchJournals().isEmpty)
  }

  @Test func deferredVideoCleanupReturnsDeferredCleanupOutcome() throws {
    let fileManager = FailingRemoveFileManager()
    let harness = try PersistenceHarness(fileManager: fileManager)
    defer { harness.removeTemporaryDirectory() }

    let videoURL = try harness.writeVideo(named: "delete-deferred.mov")
    let journal = try harness.service.saveJournal(
      duration: 1,
      videoURL: videoURL,
      transcript: "Deferred",
      thumbnailData: nil,
      eyeCueSamples: [],
      speechCueSamples: [],
      analysisStatus: .pending,
      analysisFailureReason: nil
    )
    fileManager.urlsThatFailRemoval = [videoURL]
    let coordinator = JournalDeletionCoordinator(makeJournalDeleter: { harness.service })

    let outcome = coordinator.delete(journal)

    #expect(outcome == .deferredCleanup)
    #expect(harness.fileExists(named: "delete-deferred.mov"))
    #expect(try harness.fetchJournals().isEmpty)
  }

  @Test func failedDeletionReturnsFailedOutcome() throws {
    let store = FailingJournalPersistenceStore()
    let harness = try PersistenceHarness(store: store)
    defer { harness.removeTemporaryDirectory() }

    let journal = GazerSchemaV1.Journal(
      duration: 1,
      videoFilename: "delete-failed.mov"
    )
    let coordinator = JournalDeletionCoordinator(makeJournalDeleter: { harness.service })

    let outcome = coordinator.delete(journal)

    #expect(outcome == .failed(PersistenceTestError.forcedSaveFailure.localizedDescription))
    #expect(store.deletedJournals == [journal])
    #expect(store.didRollback)
  }

}
