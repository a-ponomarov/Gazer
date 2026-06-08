
import SwiftUI

struct InfoView: View {

  let systemImageName: String
  let title: String
  let message: String
  let debugMessage: String?

  init(
    systemImageName: String,
    title: String,
    message: String,
    debugMessage: String? = nil
  ) {
    self.systemImageName = systemImageName
    self.title = title
    self.message = message
    self.debugMessage = debugMessage
  }

  var body: some View {
    ZStack {
      AppColors.background.ignoresSafeArea()

      VStack(spacing: AppLayout.largeSpacing) {
        Image(systemName: systemImageName)
          .font(.system(size: 40, weight: .semibold))
          .foregroundStyle(AppColors.secondary)

        VStack(spacing: AppLayout.smallSpacing) {
          Text(title)
            .font(.title3.weight(.semibold))
            .foregroundStyle(AppColors.primary)
            .multilineTextAlignment(.center)

          Text(message)
            .font(.subheadline)
            .foregroundStyle(AppColors.secondary)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
        }

#if DEBUG
        if let debugMessage {
          Text(debugMessage)
            .font(.footnote.monospaced())
            .foregroundStyle(AppColors.tertiary)
            .multilineTextAlignment(.center)
            .textSelection(.enabled)
        }
#endif
      }
      .padding(AppLayout.extraLargeSpacing)
      .frame(maxWidth: 420)
    }
    .preferredColorScheme(.dark)
  }

}

#Preview {
  InfoView(
    systemImageName: "externaldrive.badge.exclamationmark",
    title: String.storageUnavailableTitle,
    message: String.previewStorageUnavailableMessage,
    debugMessage: String.previewModelContainerFailedMessage
  )
}
