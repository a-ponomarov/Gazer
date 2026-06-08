
import Foundation
@testable import Gazer

enum PersistenceTestError: Error, Equatable {
  case forcedSaveFailure
}

@MainActor
final class JournalSaverDouble: JournalSaving {

  struct SaveRequest: Equatable {
    let duration: TimeInterval
    let videoURL: URL
    let transcript: String
    let thumbnailData: Data?
    let eyeCueSamples: [EyeCueSample]
    let speechCueSamples: [SpeechCueSample]
    let analysisStatus: GazerSchemaV1.AnalysisStatus
    let analysisFailureReason: RepresentationalSystemAnalysisError?
  }

  private(set) var saveRequests: [SaveRequest] = []
  var saveError: (any Error)?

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
    if let saveError {
      throw saveError
    }

    saveRequests.append(
      SaveRequest(
        duration: duration,
        videoURL: videoURL,
        transcript: transcript,
        thumbnailData: thumbnailData,
        eyeCueSamples: eyeCueSamples,
        speechCueSamples: speechCueSamples,
        analysisStatus: analysisStatus,
        analysisFailureReason: analysisFailureReason
      )
    )

    return GazerSchemaV1.Journal(
      duration: duration,
      videoFilename: videoURL.lastPathComponent,
      transcript: transcript,
      thumbnailData: thumbnailData,
      eyeCueSamplesData: eyeCueSamples.encodedData,
      speechCueSamplesData: speechCueSamples.encodedData,
      analysisStatus: analysisStatus,
      analysisFailureReason: analysisFailureReason
    )
  }

}

final class FailingRemoveFileManager: FileManager {

  var urlsThatFailRemoval: Set<URL> = []

  override func removeItem(at URL: URL) throws {
    if urlsThatFailRemoval.contains(URL) {
      throw CocoaError(.fileWriteUnknown)
    }

    try super.removeItem(at: URL)
  }

}

@MainActor
final class FailingJournalPersistenceStore: JournalPersistenceStoring {

  private(set) var insertedJournals: [GazerSchemaV1.Journal] = []
  private(set) var deletedJournals: [GazerSchemaV1.Journal] = []
  private(set) var didRollback = false

  func insert(_ journal: GazerSchemaV1.Journal) {
    insertedJournals.append(journal)
  }

  func delete(_ journal: GazerSchemaV1.Journal) {
    deletedJournals.append(journal)
  }

  func save() throws {
    throw PersistenceTestError.forcedSaveFailure
  }

  func rollback() {
    didRollback = true
  }

  func fetchJournals() throws -> [GazerSchemaV1.Journal] {
    []
  }

}
