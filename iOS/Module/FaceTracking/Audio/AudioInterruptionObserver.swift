
import AVFoundation
import Foundation

@MainActor
final class AudioInterruptionObserver {

  typealias Handler = @MainActor (AVAudioSession.InterruptionType, AVAudioSession.InterruptionReason?) -> Void

  init(handler: @escaping Handler) {
    self.handler = handler
  }

  deinit {
    if let observer {
      NotificationCenter.default.removeObserver(observer)
    }
  }

  func start() {
    guard observer == nil else {
      return
    }

    observer = NotificationCenter.default.addObserver(
      forName: AVAudioSession.interruptionNotification,
      object: AVAudioSession.sharedInstance(),
      queue: .main
    ) { [handler] notification in
      let typeRawValue = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt
      let reasonRawValue = notification.userInfo?[AVAudioSessionInterruptionReasonKey] as? UInt

      Task { @MainActor in
        guard let typeRawValue,
              let type = AVAudioSession.InterruptionType(rawValue: typeRawValue) else {
          return
        }

        let reason = reasonRawValue.flatMap(AVAudioSession.InterruptionReason.init(rawValue:))
        handler(type, reason)
      }
    }
  }

  private let handler: Handler
  private nonisolated(unsafe) var observer: NSObjectProtocol?

}
