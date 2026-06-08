
import Foundation
import Testing
@testable import Gazer

@MainActor
struct RecordingJournalPersisterTests {

  @Test func persistSavesSnapshotWithGeneratedThumbnail() async throws {
    let videoURL = URL(fileURLWithPath: "/tmp/journal-persister.mov")
    let thumbnailData = Data([1, 2, 3])
    let journalSaver = JournalSaverDouble()
    let thumbnailGenerator = VideoThumbnailGeneratorDouble(thumbnailData: thumbnailData)
    let persister = RecordingJournalPersister(
      journalSaver: journalSaver,
      videoThumbnailGenerator: thumbnailGenerator
    )

    let journalID = try await persister.persistIfNeeded(snapshot: makeSnapshot(videoURL: videoURL))

    let request = try #require(journalSaver.saveRequests.first)
    #expect(journalID != nil)
    #expect(thumbnailGenerator.requestedURLs == [videoURL])
    #expect(request.videoURL == videoURL)
    #expect(request.thumbnailData == thumbnailData)
    #expect(request.transcript == "I see it")
    #expect(request.analysisStatus == .pending)
    #expect(request.analysisFailureReason == nil)
  }

  @Test func persistSkipsPreviouslySavedVideoURL() async throws {
    let videoURL = URL(fileURLWithPath: "/tmp/journal-persister-duplicate.mov")
    let journalSaver = JournalSaverDouble()
    let thumbnailGenerator = VideoThumbnailGeneratorDouble(thumbnailData: Data([9]))
    let persister = RecordingJournalPersister(
      journalSaver: journalSaver,
      videoThumbnailGenerator: thumbnailGenerator
    )

    _ = try await persister.persistIfNeeded(snapshot: makeSnapshot(videoURL: videoURL))
    let secondJournalID = try await persister.persistIfNeeded(snapshot: makeSnapshot(videoURL: videoURL))

    #expect(secondJournalID == nil)
    #expect(journalSaver.saveRequests.count == 1)
    #expect(thumbnailGenerator.requestedURLs == [videoURL])
  }

  @Test func persistWithoutJournalSaverReturnsNil() async throws {
    let videoURL = URL(fileURLWithPath: "/tmp/journal-persister-no-saver.mov")
    let thumbnailGenerator = VideoThumbnailGeneratorDouble(thumbnailData: Data([4]))
    let persister = RecordingJournalPersister(
      journalSaver: nil,
      videoThumbnailGenerator: thumbnailGenerator
    )

    let journalID = try await persister.persistIfNeeded(snapshot: makeSnapshot(videoURL: videoURL))

    #expect(journalID == nil)
    #expect(thumbnailGenerator.requestedURLs.isEmpty)
  }

  @Test func persistPropagatesSaveError() async throws {
    let videoURL = URL(fileURLWithPath: "/tmp/journal-persister-error.mov")
    let journalSaver = JournalSaverDouble()
    journalSaver.saveError = PersistenceTestError.forcedSaveFailure
    let persister = RecordingJournalPersister(
      journalSaver: journalSaver,
      videoThumbnailGenerator: VideoThumbnailGeneratorDouble()
    )

    await #expect(throws: PersistenceTestError.forcedSaveFailure) {
      try await persister.persistIfNeeded(snapshot: makeSnapshot(videoURL: videoURL))
    }
  }

  private func makeSnapshot(videoURL: URL) -> RecordingJournalSnapshot {
    RecordingJournalSnapshot(
      duration: 2,
      videoURL: videoURL,
      transcript: "I see it",
      eyeCueSamples: [EyeCueSample(timeInterval: 0, direction: .upRight)],
      speechCueSamples: [SpeechCueSample(text: "see", startTime: 0, duration: 1)],
      analysisStatus: .pending,
      analysisFailureReason: nil
    )
  }

}
