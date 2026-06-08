
import AVKit
import SwiftData
import SwiftUI

struct JournalDetailView: View {

  @Environment(\.dismiss) private var dismiss

  @State private var viewModel: JournalDetailViewModel
  @State private var isShowingShareSheet = false
  @State private var isShowingDeleteConfirmation = false
  @State private var isShowingMissingVideoResolution = false

  init(viewModel: JournalDetailViewModel) {
    _viewModel = State(initialValue: viewModel)
  }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: AppLayout.extraLargeSpacing) {
        metadataView
        videoView
        transcriptView
      }
      .padding(AppLayout.screenPadding)
    }
    .background(AppColors.background.ignoresSafeArea())
    .navigationTitle(viewModel.journal.createdAt.formatted(.dateTime.month(.abbreviated).day()))
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItemGroup(placement: .topBarTrailing) {
        Button {
          isShowingShareSheet = true
        } label: {
          Image(systemName: "square.and.arrow.up")
        }
        .disabled(!viewModel.isVideoPresent)
        .accessibilityLabel(String.shareRecordingAccessibilityLabel)

        Button(role: .destructive) {
          isShowingDeleteConfirmation = true
        } label: {
          Image(systemName: "trash")
        }
        .accessibilityLabel(String.deleteRecordingAccessibilityLabel)
      }
    }
    .journalDetailPresentation(
      viewModel: viewModel,
      isShowingShareSheet: $isShowingShareSheet,
      isShowingDeleteConfirmation: $isShowingDeleteConfirmation,
      isShowingMissingVideoResolution: $isShowingMissingVideoResolution,
      dismiss: { dismiss() }
    )
    .task {
      viewModel.loadTimelineSamples()
      viewModel.loadPlayerIfNeeded()
      await viewModel.loadVideoDuration()
      await viewModel.analyzePendingJournalIfNeeded()
    }
    .task {
      await viewModel.syncPlaybackMetrics()
    }
    .onDisappear {
      viewModel.pausePlayback()
    }
    .onChange(of: viewModel.deleteOutcome) { _, outcome in
      if outcome == .deleted {
        dismiss()
      }
    }
    .preferredColorScheme(.dark)
  }

  private var videoView: some View {
    VStack(spacing: AppLayout.mediumSpacing) {
      Group {
        if let player = viewModel.player, viewModel.isVideoPresent {
          playableVideoView(player: player)
        } else {
          missingVideoView
        }
      }
      .background(AppColors.background, in: RoundedRectangle(cornerRadius: AppLayout.cardRadius))

      if !viewModel.speechCueSamples.isEmpty {
        playbackEyeCueStrip
        playbackTranscriptStrip
      }

      if viewModel.isVideoPresent {
        playbackSliderView
      }

    }
  }

  private func playableVideoView(player: AVPlayer) -> some View {
    VideoPlayer(player: player)
      .aspectRatio(1, contentMode: .fill)
      .frame(maxWidth: .infinity)
      .frame(minHeight: 280, maxHeight: 460)
      .clipShape(RoundedRectangle(cornerRadius: AppLayout.cardRadius))
  }

  private var playbackSliderView: some View {
    VStack(spacing: AppLayout.smallSpacing - AppLayout.spacing / 2) {
      Slider(
        value: Binding(
          get: { viewModel.currentPlaybackTime },
          set: { viewModel.seek(to: $0) }
        ),
        in: 0...viewModel.playbackSliderUpperBound,
        onEditingChanged: { isEditing in
          if isEditing {
            viewModel.beginSliderEditing()
          } else {
            viewModel.endSliderEditing()
          }
        }
      )
      .tint(AppColors.primary)
      .disabled(viewModel.videoDuration <= 0)

      HStack {
        Text(viewModel.currentPlaybackTime.timerString)
        Spacer()
        Text(viewModel.videoDuration.timerString)
      }
      .font(.caption.monospacedDigit().weight(.medium))
      .foregroundStyle(AppColors.secondary)
    }
  }

  private var playbackEyeCueStrip: some View {
    JournalTimelineStripView(
      items: timelineIndices,
      currentItem: viewModel.playbackSpeechCueSampleIndex,
      title: eyeCueText(at:),
      header: { index in
        EyeCueLiveIndicatorView(eyeLook: eyeLook(at: index))
      },
      action: seekToSpeechCueSample(at:)
    )
    .accessibilityLabel(String.eyeAccessingCuesAccessibilityLabel)
  }

  private var playbackTranscriptStrip: some View {
    JournalTimelineStripView(
      items: timelineIndices,
      currentItem: viewModel.playbackSpeechCueSampleIndex,
      title: speechCueSampleText(at:),
      footer: speechCueSampleFooter(at:),
      action: seekToSpeechCueSample(at:)
    )
    .accessibilityLabel(String.transcriptTimelineAccessibilityLabel)
  }

  private var missingVideoView: some View {
    VStack(spacing: AppLayout.mediumSpacing) {
      Image(systemName: "video.slash")
        .font(.title2)

      Text(String.videoFileUnavailable)
        .font(.subheadline.weight(.medium))

      Text(String.videoFileUnavailableMessage)
        .font(.caption)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, AppLayout.cardPadding)

      Button(role: .destructive) {
        isShowingMissingVideoResolution = true
      } label: {
        Label(String.deleteJournal, systemImage: "trash")
          .font(.caption.weight(.semibold))
      }
      .buttonStyle(.bordered)
      .padding(.top, AppLayout.smallSpacing)
    }
    .foregroundStyle(AppColors.tertiary)
    .frame(maxWidth: .infinity)
    .frame(height: 280)
  }

  private var metadataView: some View {
    HStack(spacing: AppLayout.mediumSpacing + AppLayout.stroke * 2) {
      Label(viewModel.journal.duration.timerString, systemImage: "clock")
      Text(viewModel.journal.createdAt, format: .dateTime.month(.wide).day().hour().minute())
    }
    .font(.subheadline.monospacedDigit())
    .foregroundStyle(AppColors.secondary)
  }

  private var transcriptView: some View {
    VStack(alignment: .leading, spacing: AppLayout.vInset) {
      if shouldShowAnalysisStatus {
        analysisStatusView
      }

      Text(transcriptText)
        .font(.body)
        .lineSpacing(4)
        .foregroundStyle(AppColors.primary.opacity(0.8))
    }
    .frame(maxWidth: .infinity, alignment: .leading)
  }

  private var analysisStatusView: some View {
    VStack(alignment: .leading, spacing: AppLayout.smallSpacing - AppLayout.stroke) {
      Label(analysisStatusText, systemImage: analysisStatusIconName)
        .font(.caption.weight(.medium))

      if let analysisFailureReasonText {
        Text(analysisFailureReasonText)
          .font(.caption2)
      }

      if viewModel.journal.canRetryAnalysis {
        Button {
          Task { await viewModel.retryAnalysis() }
        } label: {
          Label(
            viewModel.isRetryingAnalysis ? String.retryingAnalysis : String.retryAnalysis,
            systemImage: "arrow.clockwise"
          )
          .font(.caption.weight(.semibold))
        }
        .buttonStyle(.plain)
        .disabled(viewModel.isRetryingAnalysis)
      }
    }
    .foregroundStyle(analysisStatusColor)
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(.horizontal, AppLayout.cardPadding)
    .padding(.vertical, AppLayout.smallSpacing)
    .background(AppColors.surface, in: RoundedRectangle(cornerRadius: AppLayout.cardRadius))
  }

  private var transcriptText: String {
    let trimmedTranscript = viewModel.journal.transcript.trimmingCharacters(in: .whitespacesAndNewlines)
    return trimmedTranscript.isEmpty ? String.noTranscriptCaptured : trimmedTranscript
  }

  private var shouldShowAnalysisStatus: Bool {
    viewModel.journal.analysisStatus != .completed
  }

  private var analysisStatusText: String {
    switch viewModel.journal.analysisStatus {
    case .pending:
      String.speechPatternsPending
    case .analyzing:
      String.speechPatternsInProgress
    case .completed:
      String.speechPatternsComplete
    case .emptyTranscript:
      String.noTranscriptToAnalyze
    case .deviceNotEligible:
      String.appleIntelligenceUnsupportedOnDevice
    case .appleIntelligenceNotEnabled:
      String.appleIntelligenceNotEnabled
    case .modelNotReady:
      String.speechPatternsModelNotReady
    case .unsupportedLanguage:
      String.transcriptLanguageUnsupported
    case .safetyBlocked:
      String.speechPatternAnalysisBlockedForSafety
    case .generationFailed:
      String.speechPatternAnalysisFailed
    case .unavailable:
      String.speechPatternsUnavailable
    }
  }

  private var analysisFailureReasonText: String? {
    viewModel.journal.analysisFailureReason?.message
  }

  private var analysisStatusIconName: String {
    switch viewModel.journal.analysisStatus {
    case .pending:
      "circle"
    case .analyzing:
      "circle.dotted"
    case .completed:
      "checkmark.circle"
    case .emptyTranscript, .unavailable:
      "minus.circle"
    case .deviceNotEligible, .appleIntelligenceNotEnabled, .modelNotReady, .unsupportedLanguage:
      "exclamationmark.triangle"
    case .safetyBlocked:
      "hand.raised"
    case .generationFailed:
      "exclamationmark.circle"
    }
  }

  private var analysisStatusColor: Color {
    switch viewModel.journal.analysisStatus {
    case .safetyBlocked, .generationFailed:
      AppColors.primary.opacity(0.82)
    case .emptyTranscript, .deviceNotEligible, .appleIntelligenceNotEnabled, .modelNotReady, .unsupportedLanguage, .unavailable:
      AppColors.tertiary
    case .pending, .analyzing, .completed:
      AppColors.secondary
    }
  }

  private var timelineIndices: [Int] {
    Array(viewModel.speechCueSamples.indices)
  }

  private func seekToSpeechCueSample(at index: Int) {
    guard viewModel.speechCueSamples.indices.contains(index) else {
      return
    }

    viewModel.seek(to: viewModel.speechCueSamples[index].startTime)
  }

  private func speechCueSampleText(at index: Int) -> String {
    viewModel.speechCueSamples[index].text
  }

  private func speechCueSampleFooter(at index: Int) -> String? {
    guard let system = viewModel.speechCueSamples[index].representationalSystem else {
      return nil
    }

    return fullLabel(for: system)
  }

  private func eyeLook(at index: Int) -> EyeLook {
    guard let sample = viewModel.eyeCueSample(forSpeechCueSampleAt: index) else {
      return EyeLook()
    }

    return EyeLook(direction: sample.direction)
  }

  private func eyeCueText(at index: Int) -> String {
    guard let direction = viewModel.eyeCueSample(forSpeechCueSampleAt: index)?.direction else {
      return String.center.lowercased()
    }

    return direction.accessingCue?.string ?? String.center.lowercased()
  }

  private func fullLabel(for system: RepresentationalSystem) -> String {
    switch system {
    case .visual:
      String.visualCue
    case .auditory:
      String.auditoryCue
    case .kinesthetic:
      String.kinestheticCue
    case .digital:
      String.digitalCue
    }
  }

}

private struct EyeCueLiveIndicatorView: View {

  let eyeLook: EyeLook

  var body: some View {
    HStack(spacing: AppLayout.spacing) {
      eyeShape
      eyeShape
    }
    .accessibilityHidden(true)
  }

  private var eyeShape: some View {
    ZStack {
      Ellipse()
        .strokeBorder(AppColors.accent, lineWidth: AppLayout.stroke)
        .frame(width: 24, height: 16)
      Circle()
        .fill(AppColors.primary)
        .frame(width: 7, height: 7)
        .offset(irisOffset)
        .animation(.spring(response: 0.25, dampingFraction: 0.7), value: eyeLook.direction)
    }
    .frame(width: 24, height: 16)
  }

  private var irisOffset: CGSize {
    let xRange: CGFloat = 5
    let yRange: CGFloat = 3

    return switch eyeLook.direction {
    case .straight:
      CGSize.zero
    case .right:
      CGSize(width: xRange, height: 0)
    case .left:
      CGSize(width: -xRange, height: 0)
    case .upRight:
      CGSize(width: xRange, height: -yRange)
    case .upLeft:
      CGSize(width: -xRange, height: -yRange)
    case .downRight:
      CGSize(width: xRange, height: yRange)
    case .downLeft:
      CGSize(width: -xRange, height: yRange)
    }
  }

}
