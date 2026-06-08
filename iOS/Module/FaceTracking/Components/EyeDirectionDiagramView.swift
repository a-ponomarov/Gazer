
import SwiftUI

struct EyeDirectionDiagramView: View {

  let eyeLook: EyeLook

  init(eyeLook: EyeLook) {
    self.eyeLook = eyeLook
  }

  var body: some View {
    HStack(spacing: AppLayout.extraLargeSpacing + AppLayout.spacing) {
      eyeShape
      eyeShape
    }
    .frame(maxWidth: .infinity)
    .padding(.vertical, AppLayout.vInset)
    .background(Color.clear)
  }

  private var eyeShape: some View {
    ZStack {
      Ellipse()
        .strokeBorder(AppColors.accent, lineWidth: AppLayout.stroke)
        .frame(width: 52, height: 34)
      Circle()
        .fill(.white)
        .frame(width: 18, height: 18)
        .offset(irisOffset)
        .animation(.spring(response: 0.25, dampingFraction: 0.7), value: eyeLook.direction)
    }
    .frame(width: 52, height: 34)
  }

  private var irisOffset: CGSize {
    let xRange: CGFloat = 12
    let yRange: CGFloat = 7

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
