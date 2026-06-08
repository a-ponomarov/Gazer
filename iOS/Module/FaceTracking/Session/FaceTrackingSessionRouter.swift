
import ARKit
import CoreMedia
import Foundation
import os

protocol FaceTrackingSessionRouting: AnyObject {

  nonisolated func sessionDidUpdateEyeLook(_ eyeLook: EyeLook)
  nonisolated func sessionDidUpdateAudioSampleAvailability()
  nonisolated func sessionDidOutputAudioSampleBuffer(
    _ audioSampleBuffer: CMSampleBuffer,
    timestamp: TimeInterval?
  )
  nonisolated func sessionDidUpdateVideoFrameAvailability(timestamp: TimeInterval)
  nonisolated func sessionDidUpdateVideoFrame(timestamp: TimeInterval, capturedImage: CVPixelBuffer)
  nonisolated func sessionWasInterrupted()
  nonisolated func sessionInterruptionEnded()
  nonisolated func sessionDidFail(with error: any Error)

}

nonisolated final class FaceTrackingSessionRouter: FaceTrackingSessionRouting {

  init(
    onEyeLook: @escaping (EyeLook) -> Void,
    onAudioSampleAvailability: @escaping () -> Void,
    onAudioSample: @escaping (CMSampleBuffer, TimeInterval?) -> Void,
    onVideoFrameAvailability: @escaping (TimeInterval) -> Void,
    onVideoFrame: @escaping (TimeInterval, CVPixelBuffer) -> Void,
    onSessionInterrupted: @escaping () -> Void,
    onSessionInterruptionEnded: @escaping () -> Void,
    onSessionFailed: @escaping () -> Void
  ) {
    self.onEyeLook = onEyeLook
    self.onAudioSampleAvailability = onAudioSampleAvailability
    self.onAudioSample = onAudioSample
    self.onVideoFrameAvailability = onVideoFrameAvailability
    self.onVideoFrame = onVideoFrame
    self.onSessionInterrupted = onSessionInterrupted
    self.onSessionInterruptionEnded = onSessionInterruptionEnded
    self.onSessionFailed = onSessionFailed
  }

  func sessionDidUpdateEyeLook(_ eyeLook: EyeLook) {
    onEyeLook(eyeLook)
  }

  func sessionDidUpdateAudioSampleAvailability() {
    onAudioSampleAvailability()
  }

  func sessionDidOutputAudioSampleBuffer(
    _ audioSampleBuffer: CMSampleBuffer,
    timestamp: TimeInterval?
  ) {
    onAudioSample(audioSampleBuffer, timestamp)
  }

  func sessionDidUpdateVideoFrameAvailability(timestamp: TimeInterval) {
    onVideoFrameAvailability(timestamp)
  }

  func sessionDidUpdateVideoFrame(timestamp: TimeInterval, capturedImage: CVPixelBuffer) {
    onVideoFrame(timestamp, capturedImage)
  }

  func sessionWasInterrupted() {
    AppLog.arSession.warning("AR session was interrupted")
    onSessionInterrupted()
  }

  func sessionInterruptionEnded() {
    AppLog.arSession.info("AR session interruption ended")
    onSessionInterruptionEnded()
  }

  func sessionDidFail(with error: any Error) {
    AppLog.arSession.error("AR session failed: \(error.localizedDescription, privacy: .public)")
    onSessionFailed()
  }

  func session(_ session: ARSession, didUpdate anchors: [ARAnchor]) {
    guard let faceAnchor = anchors.first(where: { $0 is ARFaceAnchor }) as? ARFaceAnchor else {
      return
    }

    sessionDidUpdateEyeLook(faceAnchor.eyeLook)
  }

  func sessionWasInterrupted(_ session: ARSession) {
    sessionWasInterrupted()
  }

  func sessionInterruptionEnded(_ session: ARSession) {
    sessionInterruptionEnded()
  }

  func session(_ session: ARSession, didFailWithError error: any Error) {
    sessionDidFail(with: error)
  }

  private let onEyeLook: (EyeLook) -> Void
  private let onAudioSampleAvailability: () -> Void
  private let onAudioSample: (CMSampleBuffer, TimeInterval?) -> Void
  private let onVideoFrameAvailability: (TimeInterval) -> Void
  private let onVideoFrame: (TimeInterval, CVPixelBuffer) -> Void
  private let onSessionInterrupted: () -> Void
  private let onSessionInterruptionEnded: () -> Void
  private let onSessionFailed: () -> Void

}
