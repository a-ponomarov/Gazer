
import Foundation

struct JournalAnalysisRetryResult {

  let persistedSpeechCueSamples: [SpeechCueSample]?
  let persistenceError: String?

}

@MainActor
struct JournalAnalysisRetryCoordinator {

  init(
    representationalSystemAnalyzer: any RepresentationalSystemAnalyzing,
    makeAnalysisUpdater: @escaping @MainActor () -> any JournalAnalysisUpdating
  ) {
    self.representationalSystemAnalyzer = representationalSystemAnalyzer
    self.makeAnalysisUpdater = makeAnalysisUpdater
  }

  func retryAnalysis(for journal: GazerSchemaV1.Journal) async -> JournalAnalysisRetryResult {
    await analyze(journal)
  }

  func analyze(_ journal: GazerSchemaV1.Journal) async -> JournalAnalysisRetryResult {
    var persistedSpeechCueSamples: [SpeechCueSample]?
    var persistenceError: String?
    let samplesForRetry = [SpeechCueSample].decoded(from: journal.speechCueSamplesData)

    if let error = updateAnalysis(
      for: journal,
      status: .analyzing,
      failureReason: nil,
      speechCueSamples: samplesForRetry
    ) {
      persistenceError = error
    } else {
      persistedSpeechCueSamples = samplesForRetry
    }

    let result = await representationalSystemAnalyzer.analyze(
      transcription: journal.transcript,
      speechCueSamples: samplesForRetry,
      speechRecognitionError: nil
    )

    if let error = updateAnalysis(
      for: journal,
      status: result.status,
      failureReason: result.failureReason,
      speechCueSamples: result.speechCueSamples
    ) {
      persistenceError = error
    } else {
      persistedSpeechCueSamples = result.speechCueSamples
    }

    return JournalAnalysisRetryResult(
      persistedSpeechCueSamples: persistedSpeechCueSamples,
      persistenceError: persistenceError
    )
  }

  private let representationalSystemAnalyzer: any RepresentationalSystemAnalyzing
  private let makeAnalysisUpdater: @MainActor () -> any JournalAnalysisUpdating

  private func updateAnalysis(
    for journal: GazerSchemaV1.Journal,
    status: GazerSchemaV1.AnalysisStatus,
    failureReason: RepresentationalSystemAnalysisError?,
    speechCueSamples: [SpeechCueSample]
  ) -> String? {
    do {
      try makeAnalysisUpdater().updateAnalysis(
        for: journal,
        status: status,
        failureReason: failureReason,
        speechCueSamples: speechCueSamples
      )
      return nil
    } catch {
      return error.localizedDescription
    }
  }

}
