
import SwiftData
import SwiftUI
import UIKit

struct FaceTrackingView: View {

  @Environment(\.scenePhase) private var scenePhase

  @Environment(AppContainer.self) private var applicationContainer
  @Environment(AppCoordinator.self) private var coordinator

  @State private var viewModel: FaceTrackingViewModel
  private let microphonePermissionResolver = MicrophonePermissionResolver()
  @State private var isARSessionVisible = true
  @State private var isFacePointsOverlayEnabled = false
  @State private var isShowingSettings = false
  @State private var faceTrackingAvailability = FaceTrackingAvailability.checking
  @State private var microphonePermissionState = MicrophonePermissionState.checking
  @State private var foundationModelsAvailabilityError: RepresentationalSystemAnalysisError?
  @State private var microphonePermissionError: String?
#if DEBUG
  @State private var didOpenSeededJournal = false
#endif

  init(viewModel: FaceTrackingViewModel) {
    _viewModel = State(initialValue: viewModel)
  }

  var body: some View {
    ZStack {
      AppColors.background.ignoresSafeArea()

      if recordingReadiness.isRecordingInterfaceAvailable {
        ARViewContainer(
          delegate: viewModel.sessionRouter,
          delegateQueue: viewModel.sessionDelegateQueue,
          isSessionRunning: isARSessionRunning,
          sessionRestartRequestID: viewModel.arSessionRestartRequestID,
          sessionReactivationRequestID: viewModel.arSessionReactivationRequestID,
          isRecording: viewModel.isRecording,
          isFacePointsOverlayEnabled: isFacePointsOverlayEnabled
        )
        .ignoresSafeArea()
        .overlay {
          AppColors.background.opacity(0.08)
            .ignoresSafeArea()
        }
      } else {
        faceTrackingUnavailableView
      }

      VStack(spacing: 0) {
        topBar
        Spacer()
        bottomControls
      }
      .padding(.horizontal, AppLayout.screenPadding + AppLayout.stroke * 2)
      .padding(.vertical, AppLayout.screenPadding)

      if viewModel.isFinishingRecording {
        finishingOverlay
      }
    }
    .toolbar(.hidden, for: .navigationBar)
    .navigationBarBackButtonHidden(isNavigationLocked)
    .interactiveDismissDisabled(isNavigationLocked)
    .preferredColorScheme(.dark)
    .sheet(isPresented: $isShowingSettings) {
      SettingsView()
    }
    .onAppear {
      isARSessionVisible = true
      viewModel.setSceneActive(scenePhase == .active)
      UIApplication.shared.isIdleTimerDisabled = true
    }
    .task {
#if DEBUG
      await applyUITestOverridesIfNeeded()
#endif
      await refreshRecordingReadiness()
    }
    .onDisappear {
      isARSessionVisible = false
      UIApplication.shared.isIdleTimerDisabled = false
    }
    .onChange(of: scenePhase) { _, newScenePhase in
      viewModel.setSceneActive(newScenePhase == .active)
      handleScenePhaseChange(newScenePhase)

      if newScenePhase == .active {
        Task {
          await refreshRecordingReadiness()
        }
      }
    }
    .onChange(of: viewModel.recordingState) { _, newState in
      Task {
        await handleRecordingStateChange(newState)
      }
    }
    .faceTrackingAlerts(
      viewModel: viewModel,
      microphonePermissionError: $microphonePermissionError,
      openSavedJournal: { journalID in
        isARSessionVisible = false
        coordinator.openSavedJournal(journalID: journalID)
      },
      openAppSettings: openAppSettings
    )
  }

  private var isNavigationLocked: Bool {
    viewModel.isRecording || viewModel.isFinishingRecording
  }

  private var isARSessionRunning: Bool {
    isARSessionVisible && !viewModel.isFinishingRecording
  }

  private var recordingReadiness: RecordingReadiness {
    RecordingReadiness(
      faceTrackingAvailability: faceTrackingAvailability,
      microphonePermissionState: microphonePermissionState,
      foundationModelsAvailabilityError: foundationModelsAvailabilityError
    )
  }

  private var canStartRecording: Bool {
    recordingReadiness.canAttemptRecording
      && !viewModel.isAudioInterrupted
      && viewModel.isAudioReadyForRecording
      && viewModel.isFaceTrackingReadyForRecording
  }

  private var actionHandler: FaceTrackingActionHandler {
    FaceTrackingActionHandler(
      canStartRecording: {
        canStartRecording
      },
      requestMicrophonePermission: {
        let result = await microphonePermissionResolver.requestPermissionIfNeeded()
        microphonePermissionState = result.isGranted ? .granted : .denied
        return result
      },
      showMicrophonePermissionError: { errorMessage in
        guard microphonePermissionState != .denied else {
          microphonePermissionError = nil
          return
        }

        microphonePermissionError = errorMessage
      },
      prepareSpeechRecognition: {
        await viewModel.prepareSpeechRecognitionForRecording()
      },
      startWriting: {
        viewModel.startWriting()
      },
      persistJournalIfNeeded: { videoURL in
        await viewModel.persistJournalIfNeeded(videoURL: videoURL)
      },
      openSavedJournal: { journalID in
        isARSessionVisible = false
        coordinator.openSavedJournal(journalID: journalID)
      },
      resetSessionState: {
        viewModel.resetSessionState()
      },
      interruptWriting: { reason in
        viewModel.interruptWriting(reason: reason)
      }
    )
  }

  private var faceTrackingUnavailableView: some View {
    VStack(spacing: AppLayout.mediumSpacing) {
      Image(systemName: recordingReadiness.unavailableSystemImageName)
        .font(.system(size: 34, weight: .semibold))
        .foregroundStyle(AppColors.primary)

      Text(recordingReadiness.unavailableTitle)
        .font(.headline.weight(.semibold))
        .foregroundStyle(AppColors.primary)
        .multilineTextAlignment(.center)

      Text(recordingReadiness.unavailableMessage)
        .font(.subheadline)
        .foregroundStyle(AppColors.secondary)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)

      if let settingsDestination = recordingReadiness.settingsDestination {
        Button(String.openSettings) {
          openSettings(settingsDestination)
        }
        .buttonStyle(.borderedProminent)
        .tint(AppColors.primary)
        .foregroundStyle(AppColors.background)
        .padding(.top, AppLayout.smallSpacing)
      }
    }
    .padding(.horizontal, AppLayout.screenPadding + AppLayout.spacing)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(AppColors.background.ignoresSafeArea())
  }

  private var topBar: some View {
    HStack(alignment: .top, spacing: AppLayout.mediumSpacing) {
      recordingStatusView

      Spacer()

      Button {
        isFacePointsOverlayEnabled.toggle()
      } label: {
        Image(systemName: "app.background.dotted")
          .font(.subheadline.weight(.semibold))
          .foregroundStyle(AppColors.primary)
          .frame(width: 38, height: 38)
          .background(
            (isFacePointsOverlayEnabled ? AppColors.primary.opacity(0.24) : AppColors.background.opacity(0.45)),
            in: Circle()
          )
      }
      .buttonStyle(.plain)
      .disabled(!recordingReadiness.isRecordingInterfaceAvailable)
      .accessibilityLabel(String.toggleFacePointsOverlayAccessibilityLabel)
      .accessibilityValue(isFacePointsOverlayEnabled ? String.enabled : String.disabled)

      Button {
        isShowingSettings = true
      } label: {
        Image(systemName: "gearshape")
          .font(.subheadline.weight(.semibold))
          .foregroundStyle(AppColors.primary)
          .frame(width: 38, height: 38)
          .background(AppColors.background.opacity(0.45), in: Circle())
      }
      .buttonStyle(.plain)
      .disabled(isNavigationLocked)
      .accessibilityLabel(String.openSettingsAccessibilityLabel)

      Button {
        coordinator.openJournalList()
      } label: {
        Image(systemName: "photo.stack")
          .font(.subheadline.weight(.semibold))
          .foregroundStyle(AppColors.primary)
          .frame(width: 38, height: 38)
          .background(AppColors.background.opacity(0.45), in: Circle())
      }
      .buttonStyle(.plain)
      .disabled(isNavigationLocked)
      .accessibilityLabel(String.openRecordingHistoryAccessibilityLabel)
    }
    .frame(height: 38, alignment: .top)
  }

  private var recordingStatusView: some View {
    HStack(spacing: AppLayout.smallSpacing) {
      if viewModel.isRecording {
        RecordingIndicatorView(isActive: isRecordingTimelineActive)
      }

      Text(viewModel.recordingDuration.timerString)
        .font(.caption.monospacedDigit().weight(.semibold))
        .foregroundStyle(AppColors.primary)
        .padding(.horizontal, AppLayout.vInset)
        .padding(.vertical, AppLayout.smallSpacing - AppLayout.stroke)
        .background(AppColors.background.opacity(0.45), in: Capsule())
    }
  }

  private var bottomControls: some View {
    RecordButtonView(isRecording: viewModel.isRecording) {
      if viewModel.isRecording {
        viewModel.finishWriting()
      } else {
        guard canStartRecording else {
          return
        }

        Task {
          await startRecordingIfAllowed()
        }
      }
    }
    .disabled(viewModel.isFinishingRecording || (!viewModel.isRecording && !canStartRecording))
    .padding(.bottom, AppLayout.vInset)
  }

  private var isRecordingTimelineActive: Bool {
    viewModel.isRecording
      && !viewModel.isAudioInterrupted
      && viewModel.isFaceTrackingReadyForRecording
  }

  private var finishingOverlay: some View {
    VStack(spacing: AppLayout.mediumSpacing) {
      ProgressView()
        .tint(AppColors.primary)

      Text(String.finishingRecording)
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(AppColors.primary)

      Text(String.savingMovie)
        .font(.caption)
        .foregroundStyle(AppColors.secondary)
    }
    .padding(.horizontal, AppLayout.cardPadding + AppLayout.spacing)
    .padding(.vertical, AppLayout.cardPadding + AppLayout.stroke * 2)
    .background(AppColors.background.opacity(0.76), in: RoundedRectangle(cornerRadius: AppLayout.cardRadius))
    .overlay {
      RoundedRectangle(cornerRadius: AppLayout.cardRadius)
        .stroke(AppColors.accent, lineWidth: AppLayout.stroke)
    }
  }

  private func handleScenePhaseChange(_ scenePhase: ScenePhase) {
    actionHandler.handleScenePhaseChange(scenePhase)
  }

  private func startRecordingIfAllowed() async {
    await actionHandler.startRecordingIfAllowed()
  }

  private func handleRecordingStateChange(_ recordingState: RecordingState) async {
    await actionHandler.handleRecordingStateChange(recordingState)
  }

  private func refreshRecordingReadiness() async {
#if DEBUG
    faceTrackingAvailability = await actionHandler.refreshFaceTrackingAvailability(
      uiTestOverrides: applicationContainer.uiTestOverrides
    )
    microphonePermissionState = applicationContainer.uiTestOverrides.microphoneDenied
      ? .denied
      : microphonePermissionResolver.currentPermissionState()
#else
    faceTrackingAvailability = await actionHandler.refreshFaceTrackingAvailability()
    microphonePermissionState = microphonePermissionResolver.currentPermissionState()
#endif
    foundationModelsAvailabilityError = applicationContainer.representationalSystemReader.availabilityError

    if microphonePermissionState == .denied {
      microphonePermissionError = nil
    }
  }

#if DEBUG
  private func applyUITestOverridesIfNeeded() async {
    didOpenSeededJournal = await actionHandler.applyUITestOverridesIfNeeded(
      overrides: applicationContainer.uiTestOverrides,
      seededJournalID: applicationContainer.seededUITestJournalID,
      didOpenSeededJournal: didOpenSeededJournal
    )
  }
#endif

  private func openSettings(_ destination: RecordingSettingsDestination) {
    switch destination {
    case .app:
      openAppSettings()
    case .system:
      openSystemSettings()
    }
  }

  private func openAppSettings() {
    guard let settingsURL = URL(string: UIApplication.openSettingsURLString) else {
      return
    }

    UIApplication.shared.open(settingsURL)
  }

  private func openSystemSettings() {
    guard let settingsURL = URL(string: "App-Prefs:") else {
      openAppSettings()
      return
    }

    UIApplication.shared.open(settingsURL) { didOpen in
      if !didOpen {
        openAppSettings()
      }
    }
  }

}
