
import Foundation
import SwiftData
import Testing
@testable import Gazer

@MainActor
struct PersistenceTests {

  @Test func saveJournalPersistsMetadataAndSamples() throws {
    let harness = try PersistenceHarness()
    defer { harness.removeTemporaryDirectory() }

    let videoURL = try harness.writeVideo(named: "recording.mov")
    let eyeCueSamples = [
      EyeCueSample(timeInterval: 0.25, direction: .upRight),
      EyeCueSample(timeInterval: 0.5, direction: .downLeft)
    ]
    let speechCueSamples = [
      SpeechCueSample(
        text: "I can see it",
        startTime: 0.1,
        duration: 1.2,
        confidence: 0.9,
        representationalSystem: .visual
      )
    ]

    let journal = try harness.service.saveJournal(
      duration: 3.5,
      videoURL: videoURL,
      transcript: "I can see it",
      thumbnailData: Data([1, 2, 3]),
      eyeCueSamples: eyeCueSamples,
      speechCueSamples: speechCueSamples,
      analysisStatus: .completed,
      analysisFailureReason: nil
    )
    let fetchedJournals = try harness.fetchJournals()

    #expect(fetchedJournals == [journal])
    #expect(journal.duration == 3.5)
    #expect(journal.videoFilename == "recording.mov")
    #expect(journal.transcript == "I can see it")
    #expect(journal.thumbnailData == Data([1, 2, 3]))
    #expect([EyeCueSample].decoded(from: journal.eyeCueSamplesData) == eyeCueSamples)
    #expect([SpeechCueSample].decoded(from: journal.speechCueSamplesData) == speechCueSamples)
    #expect(journal.analysisStatus == .completed)
    #expect(journal.analysisFailureReason == nil)
  }

  @Test func saveJournalPersistsAnalysisFailureReason() throws {
    let harness = try PersistenceHarness()
    defer { harness.removeTemporaryDirectory() }

    let journal = try harness.service.saveJournal(
      duration: 1,
      videoURL: try harness.writeVideo(named: "failed-analysis.mov"),
      transcript: "",
      thumbnailData: nil,
      eyeCueSamples: [],
      speechCueSamples: [],
      analysisStatus: .modelNotReady,
      analysisFailureReason: .modelNotReady
    )

    #expect(try harness.fetchJournals() == [journal])
    #expect(journal.analysisStatus == .modelNotReady)
    #expect(journal.analysisFailureReason == .modelNotReady)
    #expect(journal.canRetryAnalysis)
  }

  @Test func saveJournalNormalizesConflictingAnalysisFailureReason() throws {
    let harness = try PersistenceHarness()
    defer { harness.removeTemporaryDirectory() }

    let journal = try harness.service.saveJournal(
      duration: 1,
      videoURL: try harness.writeVideo(named: "normalized-failure.mov"),
      transcript: "",
      thumbnailData: nil,
      eyeCueSamples: [],
      speechCueSamples: [],
      analysisStatus: .completed,
      analysisFailureReason: .unsupportedLanguageOrLocale
    )

    #expect(journal.analysisStatus == .unsupportedLanguage)
    #expect(journal.analysisFailureReason == .unsupportedLanguageOrLocale)
  }

  @Test func updateAnalysisNormalizesConflictingAnalysisFailureReason() throws {
    let harness = try PersistenceHarness()
    defer { harness.removeTemporaryDirectory() }

    let journal = try harness.service.saveJournal(
      duration: 1,
      videoURL: try harness.writeVideo(named: "normalized-update.mov"),
      transcript: "",
      thumbnailData: nil,
      eyeCueSamples: [],
      speechCueSamples: [],
      analysisStatus: .pending,
      analysisFailureReason: nil
    )

    try harness.service.updateAnalysis(
      for: journal,
      status: .completed,
      failureReason: .assetsUnavailable,
      speechCueSamples: []
    )

    #expect(journal.analysisStatus == .modelNotReady)
    #expect(journal.analysisFailureReason == .assetsUnavailable)
  }

  @Test func analysisStatusClearsIncompatibleFailureReason() {
    let journal = GazerSchemaV1.Journal(
      duration: 1,
      videoFilename: "cleared-failure.mov",
      analysisStatus: .modelNotReady,
      analysisFailureReason: .modelNotReady
    )

    journal.analysisStatus = .completed

    #expect(journal.analysisStatus == .completed)
    #expect(journal.analysisFailureReason == nil)
  }

  @Test func fetchJournalsReturnsNewestFirst() throws {
    let harness = try PersistenceHarness()
    defer { harness.removeTemporaryDirectory() }

    let olderJournal = GazerSchemaV1.Journal(
      createdAt: Date(timeIntervalSince1970: 10),
      duration: 1,
      videoFilename: "older.mov"
    )
    let newerJournal = GazerSchemaV1.Journal(
      createdAt: Date(timeIntervalSince1970: 20),
      duration: 1,
      videoFilename: "newer.mov"
    )
    harness.modelContext.insert(olderJournal)
    harness.modelContext.insert(newerJournal)
    try harness.modelContext.save()

    let journals = try harness.service.fetchJournals()

    #expect(journals == [newerJournal, olderJournal])
  }

  @Test func fetchJournalReturnsMatchingJournal() throws {
    let harness = try PersistenceHarness()
    defer { harness.removeTemporaryDirectory() }

    let matchingID = UUID()
    let matchingJournal = GazerSchemaV1.Journal(
      id: matchingID,
      duration: 1,
      videoFilename: "matching.mov"
    )
    let otherJournal = GazerSchemaV1.Journal(
      duration: 1,
      videoFilename: "other.mov"
    )
    harness.modelContext.insert(matchingJournal)
    harness.modelContext.insert(otherJournal)
    try harness.modelContext.save()

    let journal = try harness.service.fetchJournal(id: matchingID)

    #expect(journal == matchingJournal)
  }

  @Test func fetchJournalReturnsNilWhenJournalIsMissing() throws {
    let harness = try PersistenceHarness()
    defer { harness.removeTemporaryDirectory() }

    let journal = try harness.service.fetchJournal(id: UUID())

    #expect(journal == nil)
  }

  @Test func deleteJournalRemovesModelAndVideoFile() throws {
    let harness = try PersistenceHarness()
    defer { harness.removeTemporaryDirectory() }

    let videoURL = try harness.writeVideo(named: "delete-me.mov")
    let journal = try harness.service.saveJournal(
      duration: 2,
      videoURL: videoURL,
      transcript: "Delete me",
      thumbnailData: nil,
      eyeCueSamples: [],
      speechCueSamples: [],
      analysisStatus: .pending,
      analysisFailureReason: nil
    )

    let result = try harness.service.deleteJournal(journal)

    #expect(result == .deleted)
    #expect(try harness.fetchJournals().isEmpty)
    #expect(!harness.fileExists(named: "delete-me.mov"))
  }

  @Test func cleanupOrphanVideosRemovesOnlyUnreferencedMovieFiles() throws {
    let harness = try PersistenceHarness()
    defer { harness.removeTemporaryDirectory() }

    _ = try harness.writeVideo(named: "referenced.mov")
    _ = try harness.writeVideo(named: "orphan.mov")
    _ = try harness.writeFile(named: "notes.txt", data: Data([9]))

    let journal = GazerSchemaV1.Journal(
      duration: 1,
      videoFilename: "referenced.mov"
    )
    harness.modelContext.insert(journal)
    try harness.modelContext.save()

    try harness.service.cleanupOrphanVideos()

    #expect(harness.fileExists(named: "referenced.mov"))
    #expect(!harness.fileExists(named: "orphan.mov"))
    #expect(harness.fileExists(named: "notes.txt"))
  }

  @Test func failedSaveRollsBackAndRemovesVideoFile() throws {
    let harness = try PersistenceHarness(store: FailingJournalPersistenceStore())
    defer { harness.removeTemporaryDirectory() }

    let videoURL = try harness.writeVideo(named: "failed-save.mov")

    #expect(throws: PersistenceTestError.forcedSaveFailure) {
      try harness.service.saveJournal(
        duration: 1,
        videoURL: videoURL,
        transcript: "Rollback",
        thumbnailData: nil,
        eyeCueSamples: [],
        speechCueSamples: [],
        analysisStatus: .pending,
        analysisFailureReason: nil
      )
    }

    let store = try #require(harness.store as? FailingJournalPersistenceStore)
    #expect(store.insertedJournals.count == 1)
    #expect(store.deletedJournals == store.insertedJournals)
    #expect(store.didRollback)
    #expect(!harness.fileExists(named: "failed-save.mov"))
  }

  @Test func failedDeleteRollsBackAndKeepsVideoFile() throws {
    let store = FailingJournalPersistenceStore()
    let harness = try PersistenceHarness(store: store)
    defer { harness.removeTemporaryDirectory() }

    let videoURL = try harness.writeVideo(named: "failed-delete.mov")
    let journal = GazerSchemaV1.Journal(
      duration: 1,
      videoFilename: videoURL.lastPathComponent
    )

    #expect(throws: PersistenceTestError.forcedSaveFailure) {
      try harness.service.deleteJournal(journal)
    }

    #expect(store.deletedJournals == [journal])
    #expect(store.didRollback)
    #expect(harness.fileExists(named: "failed-delete.mov"))
  }

  @Test func failedVideoCleanupReturnsDeferredCleanupResult() throws {
    let fileManager = FailingRemoveFileManager()
    let harness = try PersistenceHarness(fileManager: fileManager)
    defer { harness.removeTemporaryDirectory() }

    let videoURL = try harness.writeVideo(named: "deferred-cleanup.mov")
    let journal = try harness.service.saveJournal(
      duration: 1,
      videoURL: videoURL,
      transcript: "Deferred cleanup",
      thumbnailData: nil,
      eyeCueSamples: [],
      speechCueSamples: [],
      analysisStatus: .pending,
      analysisFailureReason: nil
    )

    fileManager.urlsThatFailRemoval = [videoURL]
    let result = try harness.service.deleteJournal(journal)

    #expect(result == .deletedWithDeferredVideoCleanup(videoURL))
    #expect(try harness.fetchJournals().isEmpty)
    #expect(harness.fileExists(named: "deferred-cleanup.mov"))
  }

}
