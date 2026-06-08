
import SwiftUI
import UIKit

struct JournalVideoThumbnailView: View {

  let journal: GazerSchemaV1.Journal

  var body: some View {
    ZStack {
      if let thumbnailImage {
        Image(uiImage: thumbnailImage)
          .resizable()
          .scaledToFill()
      } else {
        AppColors.surface
        Image(systemName: "video")
          .font(.title3.weight(.medium))
          .foregroundStyle(AppColors.secondary)
      }
    }
    .frame(width: 108, height: 108)
    .clipShape(RoundedRectangle(cornerRadius: AppLayout.cardRadius - AppLayout.stroke * 2))
    .overlay(alignment: .bottomTrailing) {
      Text(journal.duration.timerString)
        .font(.caption2.monospacedDigit().weight(.semibold))
        .foregroundStyle(AppColors.primary)
        .padding(.horizontal, AppLayout.smallSpacing - AppLayout.stroke * 2)
        .padding(.vertical, AppLayout.spacing)
        .background(AppColors.background.opacity(0.62), in: Capsule())
        .padding(AppLayout.smallSpacing - AppLayout.stroke * 2)
    }
  }

  private var thumbnailImage: UIImage? {
    guard let thumbnailData = journal.thumbnailData else {
      return nil
    }

    return UIImage(data: thumbnailData)
  }

}
