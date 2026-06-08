
import Foundation
import Testing
@testable import Gazer

@MainActor
struct JournalAnalysisRetryCoordinatorTests {

  @Test func retryAnalysisPersistsAnalyzedSpeechSamples() async throws {
    let harness = try PersistenceHarness()
    defer { harness.removeTemporaryDirectory() }

    let originalSamples = [SpeechCueSample(text: "see", startTime: 0, duration: 1)]
    let analyzedSamples = [
      SpeechCueSample(
        text: "see",
        startTime: 0,
        duration: 1,
        representationalSystem: .visual
      )
    ]
    let journal = try harness.service.saveJournal(
      duration: 1,
      videoURL: try harness.writeVideo(named: "retry-analysis.mov"),
      transcript: "I see it",
      thumbnailData: nil,
      eyeCueSamples: [],
      speechCueSamples: originalSamples,
      analysisStatus: .modelNotReady,
      analysisFailureReason: .modelNotReady
    )
    let reader = RepresentationalSystemReaderDouble(speechCueSamples: analyzedSamples)
    let coordinator = JournalAnalysisRetryCoordinator(
      representationalSystemAnalyzer: RepresentationalSystemAnalysisService(reader: reader),
      makeAnalysisUpdater: { harness.service }
    )

    let result = await coordinator.retryAnalysis(for: journal)

    #expect(reader.didRead)
    #expect(result.persistedSpeechCueSamples == analyzedSamples)
    #expect(result.persistenceError == nil)
    #expect(journal.analysisStatus == .completed)
    #expect(journal.analysisFailureReason == nil)
    #expect([SpeechCueSample].decoded(from: journal.speechCueSamplesData) == analyzedSamples)
  }

  @Test func retryAnalysisReportsPersistenceErrorAndStillRunsAnalyzer() async throws {
    let harness = try PersistenceHarness(store: FailingJournalPersistenceStore())
    defer { harness.removeTemporaryDirectory() }

    let originalSamples = [SpeechCueSample(text: "hear", startTime: 0, duration: 1)]
    let analyzedSamples = [
      SpeechCueSample(
        text: "hear",
        startTime: 0,
        duration: 1,
        representationalSystem: .auditory
      )
    ]
    let journal = GazerSchemaV1.Journal(
      duration: 1,
      videoFilename: "failed-retry.mov",
      transcript: "I hear it",
      speechCueSamplesData: originalSamples.encodedData,
      analysisStatus: .modelNotReady,
      analysisFailureReason: .modelNotReady
    )
    let reader = RepresentationalSystemReaderDouble(speechCueSamples: analyzedSamples)
    let coordinator = JournalAnalysisRetryCoordinator(
      representationalSystemAnalyzer: RepresentationalSystemAnalysisService(reader: reader),
      makeAnalysisUpdater: { harness.service }
    )

    let result = await coordinator.retryAnalysis(for: journal)

    #expect(reader.didRead)
    #expect(result.persistedSpeechCueSamples == nil)
    #expect(result.persistenceError != nil)
  }

}
