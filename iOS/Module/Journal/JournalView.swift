
import SwiftData
import SwiftUI

struct JournalView: View {

  @Environment(AppCoordinator.self) private var coordinator
  @Environment(\.modelContext) private var modelContext
  @Environment(AppContainer.self) private var applicationContainer

  @State private var viewModel = JournalViewModel()

  var body: some View {
    Group {
      if viewModel.journals.isEmpty {
        emptyView
      } else {
        journalList
      }
    }
    .background(AppColors.background.ignoresSafeArea())
    .navigationTitle(String.historyTitle)
    .preferredColorScheme(.dark)
    .onAppear {
      viewModel.loadJournals(journalLister: journalLister)
    }
  }

  private var journalLister: any JournalListing {
    applicationContainer.journalReadService(modelContext: modelContext)
  }

  private var emptyView: some View {
    VStack(spacing: AppLayout.cardPadding + AppLayout.stroke * 2) {
      Image(systemName: "face.smiling.inverse")
        .font(.system(size: 52, weight: .light))
        .foregroundStyle(AppColors.primary)

      VStack(spacing: AppLayout.smallSpacing - AppLayout.spacing / 2) {
        Text(String.noRecordings)
          .font(.title3.weight(.semibold))
          .foregroundStyle(AppColors.primary)
        Text(String.noRecordingsMessage)
          .font(.subheadline)
          .foregroundStyle(AppColors.tertiary)
          .multilineTextAlignment(.center)
      }

    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .padding(AppLayout.extraLargeSpacing + AppLayout.smallSpacing)
  }

  private var journalList: some View {
    List {
      ForEach(viewModel.journals, id: \.id) { journal in
        Button {
          coordinator.openJournalDetail(journalID: journal.id)
        } label: {
          JournalRowView(journal: journal)
        }
        .buttonStyle(.plain)
        .listRowInsets(
          EdgeInsets(
            top: AppLayout.smallSpacing,
            leading: AppLayout.screenPadding,
            bottom: AppLayout.smallSpacing,
            trailing: AppLayout.screenPadding
          )
        )
        .listRowSeparator(.hidden)
        .listRowBackground(AppColors.background)
      }
    }
    .listStyle(.plain)
    .scrollIndicators(.hidden)
    .scrollContentBackground(.hidden)
  }

}

private struct JournalRowView: View {

  let journal: GazerSchemaV1.Journal

  var body: some View {
    HStack(alignment: .top, spacing: AppLayout.mediumSpacing) {
      JournalVideoThumbnailView(journal: journal)

      VStack(alignment: .leading, spacing: AppLayout.smallSpacing) {
        Text(journal.createdAt, format: .dateTime.month(.abbreviated).day().hour().minute())
          .font(.headline.weight(.semibold))
          .foregroundStyle(AppColors.primary)

        Text(summaryText)
          .font(.subheadline)
          .foregroundStyle(AppColors.secondary)
          .lineLimit(4)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .padding(AppLayout.mediumSpacing)
    .background(AppColors.surface, in: RoundedRectangle(cornerRadius: AppLayout.cardRadius))
    .overlay {
      RoundedRectangle(cornerRadius: AppLayout.cardRadius)
        .stroke(AppColors.accent, lineWidth: AppLayout.stroke)
    }
  }

  private var summaryText: String {
    let trimmedTranscript = journal.transcript.trimmingCharacters(in: .whitespacesAndNewlines)
    return trimmedTranscript.isEmpty ? String.noTranscriptCaptured : trimmedTranscript
  }

}
