
import SwiftUI

private struct JournalDetailPresentationModifier: ViewModifier {

  let viewModel: JournalDetailViewModel
  @Binding var isShowingShareSheet: Bool
  @Binding var isShowingDeleteConfirmation: Bool
  @Binding var isShowingMissingVideoResolution: Bool
  let dismiss: () -> Void

  func body(content: Content) -> some View {
    content
      .confirmationDialog(
        String.deleteThisRecordingTitle,
        isPresented: $isShowingDeleteConfirmation,
        titleVisibility: .visible
      ) {
        Button(String.delete, role: .destructive) {
          viewModel.deleteJournal()
        }
        Button(String.cancel, role: .cancel) {}
      }
      .confirmationDialog(
        String.missingVideoResolutionTitle,
        isPresented: $isShowingMissingVideoResolution,
        titleVisibility: .visible
      ) {
        Button(String.deleteJournal, role: .destructive) {
          viewModel.deleteJournal()
        }
        Button(String.keepJournal, role: .cancel) {}
      } message: {
        Text(String.missingVideoResolutionMessage)
      }
      .alert(
        deleteAlertTitle,
        isPresented: Binding(
          get: { deleteAlertMessage != nil },
          set: { if !$0 { handleDeleteAlertDismiss() } }
        ),
        presenting: deleteAlertMessage
      ) { _ in
        Button(String.ok, role: .cancel) { handleDeleteAlertDismiss() }
      } message: { message in
        Text(message)
      }
      .alert(
        String.analysisRetryFailedTitle,
        isPresented: Binding(
          get: { viewModel.analysisRetryError != nil },
          set: { if !$0 { viewModel.analysisRetryError = nil } }
        ),
        presenting: viewModel.analysisRetryError
      ) { _ in
        Button(String.ok, role: .cancel) { viewModel.analysisRetryError = nil }
      } message: { message in
        Text(message)
      }
      .sheet(isPresented: $isShowingShareSheet) {
        ShareSheetView(items: [viewModel.videoURL])
      }
  }

  private var deleteAlertTitle: String {
    if case .deferredCleanup = viewModel.deleteOutcome {
      return String.deleteCleanupDeferredTitle
    }
    return String.deleteFailedTitle
  }

  private var deleteAlertMessage: String? {
    switch viewModel.deleteOutcome {
    case .deferredCleanup:
      String.deleteCleanupDeferredMessage
    case let .failed(message):
      message
    case .deleted, nil:
      nil
    }
  }

  private func handleDeleteAlertDismiss() {
    let outcome = viewModel.deleteOutcome
    viewModel.deleteOutcome = nil

    if case .deferredCleanup = outcome {
      dismiss()
    }
  }

}

extension View {

  func journalDetailPresentation(
    viewModel: JournalDetailViewModel,
    isShowingShareSheet: Binding<Bool>,
    isShowingDeleteConfirmation: Binding<Bool>,
    isShowingMissingVideoResolution: Binding<Bool>,
    dismiss: @escaping () -> Void
  ) -> some View {
    modifier(
      JournalDetailPresentationModifier(
        viewModel: viewModel,
        isShowingShareSheet: isShowingShareSheet,
        isShowingDeleteConfirmation: isShowingDeleteConfirmation,
        isShowingMissingVideoResolution: isShowingMissingVideoResolution,
        dismiss: dismiss
      )
    )
  }

}
