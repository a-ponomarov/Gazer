
import Foundation
import Testing
@testable import Gazer

@MainActor
struct JournalDetailViewModelTests {

  @Test func pendingJournalAnalysisUpdatesPlaybackSpeechCueSamples() async throws {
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
      videoURL: try harness.writeVideo(named: "detail-pending-analysis.mov"),
      transcript: "I see it",
      thumbnailData: nil,
      eyeCueSamples: [],
      speechCueSamples: originalSamples,
      analysisStatus: .pending,
      analysisFailureReason: nil
    )
    let viewModel = JournalDetailViewModel(
      journal: journal,
      representationalSystemAnalyzer: RepresentationalSystemAnalysisService(
        reader: RepresentationalSystemReaderDouble(speechCueSamples: analyzedSamples)
      ),
      makeJournalPersistence: { harness.service }
    )

    viewModel.loadTimelineSamples()
    await viewModel.analyzePendingJournalIfNeeded()

    #expect(journal.analysisStatus == .completed)
    #expect(viewModel.speechCueSamples == analyzedSamples)
    #expect(viewModel.playbackSpeechCueSample == analyzedSamples[0])
    #expect(viewModel.analysisRetryError == nil)
  }

  @Test func pendingJournalWithEmptyTranscriptStoresEmptyTranscriptStatus() async throws {
    let harness = try PersistenceHarness()
    defer { harness.removeTemporaryDirectory() }

    let reader = RepresentationalSystemReaderDouble()
    let journal = try harness.service.saveJournal(
      duration: 1,
      videoURL: try harness.writeVideo(named: "detail-empty-analysis.mov"),
      transcript: "   ",
      thumbnailData: nil,
      eyeCueSamples: [],
      speechCueSamples: [],
      analysisStatus: .pending,
      analysisFailureReason: nil
    )
    let viewModel = JournalDetailViewModel(
      journal: journal,
      representationalSystemAnalyzer: RepresentationalSystemAnalysisService(reader: reader),
      makeJournalPersistence: { harness.service }
    )

    await viewModel.analyzePendingJournalIfNeeded()

    #expect(journal.analysisStatus == .emptyTranscript)
    #expect(journal.analysisFailureReason == nil)
    #expect(!reader.didRead)
  }

  @Test func pendingJournalWithUnavailableReaderStoresFailureReason() async throws {
    let harness = try PersistenceHarness()
    defer { harness.removeTemporaryDirectory() }

    let availabilityError = RepresentationalSystemAnalysisError.modelNotReady
    let journal = try harness.service.saveJournal(
      duration: 1,
      videoURL: try harness.writeVideo(named: "detail-unavailable-analysis.mov"),
      transcript: "I see it",
      thumbnailData: nil,
      eyeCueSamples: [],
      speechCueSamples: [],
      analysisStatus: .pending,
      analysisFailureReason: nil
    )
    let viewModel = JournalDetailViewModel(
      journal: journal,
      representationalSystemAnalyzer: RepresentationalSystemAnalysisService(
        reader: RepresentationalSystemReaderDouble(availabilityError: availabilityError)
      ),
      makeJournalPersistence: { harness.service }
    )

    await viewModel.analyzePendingJournalIfNeeded()

    #expect(journal.analysisStatus == availabilityError.analysisStatus)
    #expect(journal.analysisFailureReason == availabilityError)
  }

  @Test func retryAnalysisUpdatesPlaybackSpeechCueSamples() async throws {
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
      videoURL: try harness.writeVideo(named: "detail-retry-analysis.mov"),
      transcript: "I see it",
      thumbnailData: nil,
      eyeCueSamples: [],
      speechCueSamples: originalSamples,
      analysisStatus: .modelNotReady,
      analysisFailureReason: .modelNotReady
    )
    let viewModel = JournalDetailViewModel(
      journal: journal,
      representationalSystemAnalyzer: RepresentationalSystemAnalysisService(
        reader: RepresentationalSystemReaderDouble(speechCueSamples: analyzedSamples)
      ),
      makeJournalPersistence: { harness.service }
    )

    viewModel.loadTimelineSamples()
    await viewModel.retryAnalysis()

    #expect(viewModel.speechCueSamples == analyzedSamples)
    #expect(viewModel.playbackSpeechCueSample == analyzedSamples[0])
    #expect(viewModel.analysisRetryError == nil)
  }

  @Test func deleteJournalPausesPlaybackAndStoresOutcome() throws {
    let harness = try PersistenceHarness()
    defer { harness.removeTemporaryDirectory() }

    let journal = try harness.service.saveJournal(
      duration: 1,
      videoURL: try harness.writeVideo(named: "detail-delete.mov"),
      transcript: "Delete",
      thumbnailData: nil,
      eyeCueSamples: [],
      speechCueSamples: [],
      analysisStatus: .pending,
      analysisFailureReason: nil
    )
    let viewModel = JournalDetailViewModel(
      journal: journal,
      representationalSystemAnalyzer: RepresentationalSystemAnalysisService(
        reader: RepresentationalSystemReaderDouble()
      ),
      makeJournalPersistence: { harness.service }
    )

    viewModel.deleteJournal()

    #expect(viewModel.deleteOutcome == .deleted)
  }

}
