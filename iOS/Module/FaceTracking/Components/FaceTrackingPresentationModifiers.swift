
import SwiftUI

private struct FaceTrackingAlertsModifier: ViewModifier {

  let viewModel: FaceTrackingViewModel
  @Binding var microphonePermissionError: String?
  let openSavedJournal: (UUID) -> Void
  let openAppSettings: () -> Void

  func body(content: Content) -> some View {
    content
      .alert(
        String.recordingFailedTitle,
        isPresented: Binding(
          get: { viewModel.recordingFailureReason != nil },
          set: { if !$0 { viewModel.resetSessionState() } }
        ),
        presenting: viewModel.recordingFailureReason
      ) { _ in
        Button(String.ok, role: .cancel) { viewModel.resetSessionState() }
      } message: { message in
        Text(message)
      }
      .alert(
        String.recordingInterruptedTitle,
        isPresented: Binding(
          get: { viewModel.recordingInterruption != nil },
          set: { if !$0 { viewModel.resetSessionState() } }
        ),
        presenting: viewModel.recordingInterruption
      ) { interruption in
        if let savedJournalID = viewModel.savedJournalID, interruption.partialVideoURL != nil {
          Button(String.openRecording) {
            openSavedJournal(savedJournalID)
            viewModel.resetSessionState()
          }
        }

        Button(String.ok, role: .cancel) { viewModel.resetSessionState() }
      } message: { interruption in
        Text(interruption.message)
      }
      .alert(
        String.microphonePermissionRequiredTitle,
        isPresented: Binding(
          get: { microphonePermissionError != nil },
          set: { if !$0 { microphonePermissionError = nil } }
        ),
        presenting: microphonePermissionError
      ) { _ in
        Button(String.openSettings) {
          microphonePermissionError = nil
          openAppSettings()
        }
        Button(String.ok, role: .cancel) { microphonePermissionError = nil }
      } message: { message in
        Text(message)
      }
      .alert(
        String.saveFailedTitle,
        isPresented: Binding(
          get: { viewModel.saveError != nil },
          set: { if !$0 { viewModel.saveError = nil } }
        ),
        presenting: viewModel.saveError
      ) { _ in
        Button(String.ok, role: .cancel) { viewModel.saveError = nil }
      } message: { message in
        Text(message)
      }
  }

}

extension View {

  func faceTrackingAlerts(
    viewModel: FaceTrackingViewModel,
    microphonePermissionError: Binding<String?>,
    openSavedJournal: @escaping (UUID) -> Void,
    openAppSettings: @escaping () -> Void
  ) -> some View {
    modifier(
      FaceTrackingAlertsModifier(
        viewModel: viewModel,
        microphonePermissionError: microphonePermissionError,
        openSavedJournal: openSavedJournal,
        openAppSettings: openAppSettings
      )
    )
  }

}
