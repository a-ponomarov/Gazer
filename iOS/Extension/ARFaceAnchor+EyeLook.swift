
import ARKit
import Foundation

extension ARFaceAnchor {

  nonisolated var eyeLook: EyeLook {
    EyeLook(
      up: averagedBlendShapeValue(.eyeLookUpRight, .eyeLookUpLeft),
      down: averagedBlendShapeValue(.eyeLookDownRight, .eyeLookDownLeft),
      left: blendShapes[.eyeLookInLeft]?.floatValue ?? 0,
      right: blendShapes[.eyeLookInRight]?.floatValue ?? 0
    )
  }

  private nonisolated func averagedBlendShapeValue(
    _ firstKey: ARFaceAnchor.BlendShapeLocation,
    _ secondKey: ARFaceAnchor.BlendShapeLocation
  ) -> Float {
    let values = [blendShapes[firstKey]?.floatValue, blendShapes[secondKey]?.floatValue].compactMap(\.self)
    guard !values.isEmpty else {
      return 0
    }

    return values.reduce(0, +) / Float(values.count)
  }

}
