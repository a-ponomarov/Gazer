
import SwiftUI

enum AppFont {

  // MARK: - Display

  static let display = Font.system(size: 52, weight: .light)
  static let displayMedium = Font.system(size: 38, weight: .medium)

  // MARK: - Title

  static let title = Font.title3.weight(.semibold)
  static let headline = Font.headline.weight(.semibold)
  static let subtitle = Font.subheadline
  static let subtitleMedium = Font.subheadline.weight(.medium)
  static let subtitleSemibold = Font.subheadline.weight(.semibold)

  // MARK: - Body

  static let body = Font.body
  static let serifBody = Font.system(.body, design: .serif)

  // MARK: - Caption

  static let caption = Font.caption
  static let captionMedium = Font.caption.weight(.medium)
  static let captionSemibold = Font.caption.weight(.semibold)
  static let captionBold = Font.caption.weight(.bold)
  static let captionMonospaced = Font.caption.monospacedDigit().weight(.semibold)
  static let caption2Monospaced = Font.caption2.monospacedDigit().weight(.semibold)

  // MARK: - Button

  static let button = Font.system(size: 17, weight: .semibold)

}
