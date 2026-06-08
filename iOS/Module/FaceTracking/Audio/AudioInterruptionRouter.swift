
import AVFoundation
import Foundation
import os

@MainActor
final class AudioInterruptionRouter {

  init(
    onInterruptionBegan: @escaping (RecordingInterruptionReason) -> Void,
    onInterruptionEnded: @escaping () -> Void
  ) {
    self.onInterruptionBegan = onInterruptionBegan
    self.onInterruptionEnded = onInterruptionEnded
  }

  func start() {
    guard observer == nil else {
      return
    }

    let observer = AudioInterruptionObserver { [weak self] type, reason in
      self?.handle(type: type, reason: reason)
    }
    observer.start()
    self.observer = observer
  }

  func handle(
    type: AVAudioSession.InterruptionType,
    reason: AVAudioSession.InterruptionReason?
  ) {
    switch type {
    case .began:
      let mapped = Self.mappedInterruptionReason(from: reason)
      AppLog.audioSession.warning("Audio session interruption began: \(String(describing: mapped), privacy: .public)")
      onInterruptionBegan(mapped)
    case .ended:
      AppLog.audioSession.info("Audio session interruption ended")
      onInterruptionEnded()
    @unknown default:
      AppLog.audioSession.warning("Unknown audio session interruption type: \(String(describing: type), privacy: .public)")
    }
  }

  static func mappedInterruptionReason(
    from reason: AVAudioSession.InterruptionReason?
  ) -> RecordingInterruptionReason {
    guard let reason else {
      return .default
    }

    switch reason {
    case .default:
      return .default
    case .builtInMicMuted:
      return .builtInMicMuted
    case .routeDisconnected:
      return .routeDisconnected
    case .appWasSuspended:
      return .appWasSuspended
    @unknown default:
      return .default
    }
  }

  private let onInterruptionBegan: (RecordingInterruptionReason) -> Void
  private let onInterruptionEnded: () -> Void
  private var observer: AudioInterruptionObserver?

}
