
import Foundation
import Observation
import OSLog
import SwiftData

@MainActor
@Observable
final class AppContainer {

  let coordinator = AppCoordinator()
  let representationalSystemReader = RepresentationalSystemReader()
  let representationalSystemAnalyzer: any RepresentationalSystemAnalyzing
  let speechRecognizer = SpeechRecognizer()
  let movieWriter = MovieWriter()
  var faceTrackingModuleFactory: FaceTrackingModuleFactory {
    FaceTrackingModuleFactory(
      speechRecognizer: speechRecognizer,
      movieWriter: movieWriter
    )
  }

#if DEBUG
  let uiTestOverrides: UITestOverrides
  private(set) var seededUITestJournalID: UUID?

  init(uiTestOverrides: UITestOverrides = .fromProcessArguments) {
    self.representationalSystemAnalyzer = RepresentationalSystemAnalysisService(
      reader: representationalSystemReader
    )
    self.uiTestOverrides = uiTestOverrides
  }
#else
  init() {
    self.representationalSystemAnalyzer = RepresentationalSystemAnalysisService(
      reader: representationalSystemReader
    )
  }
#endif

  func makeFaceTrackingViewModel(modelContext: ModelContext) -> FaceTrackingViewModel {
    faceTrackingModuleFactory.makeViewModel(
      journalSaver: journalSaver(modelContext: modelContext)
    )
  }

  func makeJournalDetailViewModel(
    journal: GazerSchemaV1.Journal,
    modelContext: ModelContext
  ) -> JournalDetailViewModel {
    JournalDetailViewModel(
      journal: journal,
      representationalSystemAnalyzer: representationalSystemAnalyzer,
      makeJournalPersistence: { [weak self] in
        guard let self else {
          return JournalPersistenceService(modelContext: modelContext)
        }
        return self.journalDetailPersistence(modelContext: modelContext)
      }
    )
  }

  func journalSaver(modelContext: ModelContext) -> any JournalSaving {
    journalPersistenceService(modelContext: modelContext)
  }

  func journalDetailPersistence(
    modelContext: ModelContext
  ) -> any JournalAnalysisUpdating & JournalDeleting {
    journalPersistenceService(modelContext: modelContext)
  }

  func journalCleaner(modelContext: ModelContext) -> any JournalCleaning {
    JournalPersistenceService(modelContext: modelContext)
  }

  func journalReadService(modelContext: ModelContext) -> any JournalListing & JournalFetching {
    JournalPersistenceService(modelContext: modelContext)
  }

  private func journalPersistenceService(modelContext: ModelContext) -> JournalPersistenceService {
    JournalPersistenceService(modelContext: modelContext)
  }

#if DEBUG
  func seedUITestDataIfNeeded(modelContext: ModelContext) {
    guard uiTestOverrides.seedsJournal, seededUITestJournalID == nil else {
      return
    }

    let analysisStatus: GazerSchemaV1.AnalysisStatus = uiTestOverrides.analysisUnavailable
      ? .unavailable
      : .completed
    let journal = GazerSchemaV1.Journal(
      duration: 12.5,
      videoFilename: String.uiTestMissingVideoFilename,
      transcript: String.uiTestTranscript,
      analysisStatus: analysisStatus
    )
    modelContext.insert(journal)

    do {
      try modelContext.save()
      seededUITestJournalID = journal.id
    } catch {
      AppLog.persistence.warning("Failed to seed UI test journal: \(error.localizedDescription, privacy: .public)")
    }
  }
#endif

}
