
import SwiftData
import SwiftUI

struct JournalDetailLoaderView: View {

  let journalID: UUID

  @Environment(\.modelContext) private var modelContext
  @Environment(AppContainer.self) private var applicationContainer

  @State private var viewModel = JournalDetailLoaderViewModel()

  var body: some View {
    Group {
      if let journal = viewModel.journal {
        JournalDetailView(
          viewModel: applicationContainer.makeJournalDetailViewModel(
            journal: journal,
            modelContext: modelContext
          )
        )
      } else if viewModel.hasLoaded {
        missingJournalView
      } else {
        loadingView
      }
    }
    .task(id: journalID) {
      viewModel.loadJournal(id: journalID, journalFetcher: journalFetcher)
    }
  }

  private var journalFetcher: any JournalFetching {
    applicationContainer.journalReadService(modelContext: modelContext)
  }

  private var loadingView: some View {
    ProgressView()
      .tint(AppColors.primary)
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .background(AppColors.background.ignoresSafeArea())
  }

  private var missingJournalView: some View {
    VStack(spacing: AppLayout.mediumSpacing) {
      Image(systemName: "questionmark.folder")
        .font(.system(size: 32, weight: .light))
        .foregroundStyle(AppColors.tertiary)

      Text(String.recordingUnavailableTitle)
        .font(.headline.weight(.semibold))
        .foregroundStyle(AppColors.primary)

      Text(String.recordingUnavailableMessage)
        .font(.subheadline)
        .foregroundStyle(AppColors.secondary)
        .multilineTextAlignment(.center)
    }
    .padding(AppLayout.screenPadding)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(AppColors.background.ignoresSafeArea())
  }

}
