
import Foundation
import Testing
@testable import Gazer

@MainActor
struct JournalViewModelTests {

  @Test func loadJournalsStoresFetchedJournalsAndClearsPreviousError() {
    let journals = [
      GazerSchemaV1.Journal(duration: 1, videoFilename: "first.mov"),
      GazerSchemaV1.Journal(duration: 2, videoFilename: "second.mov")
    ]
    let viewModel = JournalViewModel()
    viewModel.loadJournals(journalLister: JournalListerDouble(error: JournalListingTestError.failed))

    viewModel.loadJournals(journalLister: JournalListerDouble(journals: journals))

    #expect(viewModel.journals == journals)
    #expect(viewModel.loadError == nil)
  }

  @Test func failedLoadClearsJournalsAndStoresError() {
    let viewModel = JournalViewModel()
    viewModel.loadJournals(
      journalLister: JournalListerDouble(
        journals: [GazerSchemaV1.Journal(duration: 1, videoFilename: "existing.mov")]
      )
    )

    viewModel.loadJournals(journalLister: JournalListerDouble(error: JournalListingTestError.failed))

    #expect(viewModel.journals.isEmpty)
    #expect(viewModel.loadError == JournalListingTestError.failed.localizedDescription)
  }

}

private enum JournalListingTestError: Error {
  case failed
}

@MainActor
private struct JournalListerDouble: JournalListing {

  let journals: [GazerSchemaV1.Journal]
  let error: (any Error)?

  init(
    journals: [GazerSchemaV1.Journal] = [],
    error: (any Error)? = nil
  ) {
    self.journals = journals
    self.error = error
  }

  func fetchJournals() throws -> [GazerSchemaV1.Journal] {
    if let error {
      throw error
    }

    return journals
  }

}
