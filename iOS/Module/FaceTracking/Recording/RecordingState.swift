
import Foundation

enum RecordingState: Equatable {

  case idle
  case recording
  case finishing
  case completed(URL)
  case interrupted(RecordingInterruptionReason, partialVideoURL: URL?)
  case failed(String)

  var diagnosticDescription: String {
    switch self {
    case .idle:
      String.recordingStateIdle
    case .recording:
      String.recordingStateRecording
    case .finishing:
      String.recordingStateFinishing
    case let .completed(url):
      String.completedRecordingState(fileName: url.lastPathComponent)
    case let .interrupted(reason, partialVideoURL):
      String.interruptedRecordingState(
        reason: reason.diagnosticDescription,
        partialVideoURL: partialVideoURL
      )
    case let .failed(reason):
      String.failedRecordingState(reason: reason)
    }
  }

}

enum RecordingInterruptionReason: Equatable {

  case `default`
  case builtInMicMuted
  case routeDisconnected
  case sceneBecameInactive
  case sceneWasBackgrounded
  case appWasSuspended
  case arSessionInterrupted
  case arSessionFailed

  var message: String {
    switch self {
    case .default:
      String.recordingInterruptedDefault
    case .builtInMicMuted:
      String.recordingInterruptedBuiltInMicMuted
    case .routeDisconnected:
      String.recordingInterruptedRouteDisconnected
    case .sceneBecameInactive:
      String.recordingInterruptedSceneBecameInactive
    case .sceneWasBackgrounded:
      String.recordingInterruptedSceneWasBackgrounded
    case .appWasSuspended:
      String.recordingInterruptedAppWasSuspended
    case .arSessionInterrupted:
      String.recordingInterruptedARSessionInterrupted
    case .arSessionFailed:
      String.recordingInterruptedARSessionFailed
    }
  }

  var diagnosticDescription: String {
    switch self {
    case .default:
      String.recordingInterruptionDefault
    case .builtInMicMuted:
      String.recordingInterruptionBuiltInMicMuted
    case .routeDisconnected:
      String.recordingInterruptionRouteDisconnected
    case .sceneBecameInactive:
      String.recordingInterruptionSceneInactive
    case .sceneWasBackgrounded:
      String.recordingInterruptionSceneBackgrounded
    case .appWasSuspended:
      String.recordingInterruptionAppSuspended
    case .arSessionInterrupted:
      String.recordingInterruptionARSessionInterrupted
    case .arSessionFailed:
      String.recordingInterruptionARSessionFailed
    }
  }

}

struct RecordingInterruption {

  let reason: RecordingInterruptionReason
  let partialVideoURL: URL?

  var message: String {
    if partialVideoURL == nil {
      return reason.message + String.space + String.partialRecordingWasNotSaved
    }

    return reason.message + String.space + String.partialRecordingWasSaved
  }

}
