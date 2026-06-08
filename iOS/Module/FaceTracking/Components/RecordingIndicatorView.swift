
import SwiftUI

struct RecordingIndicatorView: View {

  let isActive: Bool

  @State private var isPulsing = false

  var body: some View {
    HStack(spacing: AppLayout.smallSpacing - AppLayout.spacing / 2) {
      Circle()
        .fill(AppColors.primary)
        .frame(width: 7, height: 7)
        .opacity(isActive && isPulsing ? 0.35 : 1.0)
        .animation(
          isActive ? .easeInOut(duration: 0.8).repeatForever(autoreverses: true) : .default,
          value: isPulsing
        )

      Text(String.recording)
        .font(.caption.weight(.bold))
        .foregroundStyle(AppColors.primary)
    }
    .padding(.horizontal, AppLayout.vInset)
    .padding(.vertical, AppLayout.smallSpacing - AppLayout.stroke)
    .background(AppColors.background.opacity(0.45), in: Capsule())
    .onAppear { isPulsing = isActive }
    .onChange(of: isActive) { _, isActive in
      isPulsing = isActive
    }
  }

}
