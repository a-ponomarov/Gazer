
import Foundation
import Testing
@testable import Gazer

@MainActor
struct JournalDetailLoaderViewModelTests {

  @Test func loadJournalStoresFetchedJournalAndMarksLoaded() {
    let journalID = UUID()
    let journal = GazerSchemaV1.Journal(
      id: journalID,
      duration: 1,
      videoFilename: "detail.mov"
    )
    let viewModel = JournalDetailLoaderViewModel()

    viewModel.loadJournal(
      id: journalID,
      journalFetcher: JournalFetcherDouble(journal: journal)
    )

    #expect(viewModel.journal == journal)
    #expect(viewModel.hasLoaded)
    #expect(viewModel.loadError == nil)
  }

  @Test func missingJournalMarksLoadedWithoutError() {
    let viewModel = JournalDetailLoaderViewModel()

    viewModel.loadJournal(
      id: UUID(),
      journalFetcher: JournalFetcherDouble(journal: nil)
    )

    #expect(viewModel.journal == nil)
    #expect(viewModel.hasLoaded)
    #expect(viewModel.loadError == nil)
  }

  @Test func failedLoadClearsJournalAndStoresError() {
    let viewModel = JournalDetailLoaderViewModel()
    viewModel.loadJournal(
      id: UUID(),
      journalFetcher: JournalFetcherDouble(error: JournalFetchingTestError.failed)
    )

    #expect(viewModel.journal == nil)
    #expect(viewModel.hasLoaded)
    #expect(viewModel.loadError == JournalFetchingTestError.failed.localizedDescription)
  }

}

private enum JournalFetchingTestError: Error {
  case failed
}

@MainActor
private struct JournalFetcherDouble: JournalFetching {

  let journal: GazerSchemaV1.Journal?
  let error: (any Error)?

  init(
    journal: GazerSchemaV1.Journal? = nil,
    error: (any Error)? = nil
  ) {
    self.journal = journal
    self.error = error
  }

  func fetchJournal(id: UUID) throws -> GazerSchemaV1.Journal? {
    if let error {
      throw error
    }

    return journal
  }

}
