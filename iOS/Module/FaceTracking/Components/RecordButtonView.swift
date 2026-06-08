
import SwiftUI
import UIKit

struct RecordButtonView: View {

  let isRecording: Bool

  let action: () -> Void

  var body: some View {
    Button {
      let generator = UIImpactFeedbackGenerator(style: .heavy)
      generator.impactOccurred()
      action()
    } label: {
      ZStack {
        Circle()
          .fill(isRecording ? AppColors.primary : AppColors.background.opacity(0.55))
          .frame(width: 78, height: 78)
          .overlay {
            Circle()
              .stroke((isRecording ? AppColors.primary : AppColors.accent).opacity(isRecording ? 1 : 0.7), lineWidth: AppLayout.stroke * 2)
          }

        Image(systemName: isRecording ? "stop.fill" : "moonphase.full.moon")
          .font(.system(size: isRecording ? 28 : 38, weight: .medium))
          .foregroundStyle(isRecording ? AppColors.background : AppColors.primary)
      }
      .padding(AppLayout.smallSpacing)
      .background(AppColors.background.opacity(0.35), in: Circle())
    }
    .buttonStyle(.plain)
    .accessibilityLabel(isRecording ? String.stopRecordingAccessibilityLabel : String.startRecordingAccessibilityLabel)
  }

}
