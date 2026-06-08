
import Foundation
import Testing
@testable import Gazer

@MainActor
struct RecordingStateTests {

  @Test func completedDiagnosticDescriptionIncludesFilename() {
    let url = URL(fileURLWithPath: "/tmp/recording.mov")

    #expect(RecordingState.completed(url).diagnosticDescription == "Completed: recording.mov")
  }

  @Test func interruptedDiagnosticDescriptionReflectsPartialVideoAvailability() {
    let url = URL(fileURLWithPath: "/tmp/partial.mov")

    #expect(
      RecordingState.interrupted(
        .routeDisconnected,
        partialVideoURL: nil
      ).diagnosticDescription == "Interrupted: Route disconnected, no partial video"
    )
    #expect(
      RecordingState.interrupted(
        .routeDisconnected,
        partialVideoURL: url
      ).diagnosticDescription == "Interrupted: Route disconnected, partial video saved"
    )
  }

  @Test func recordingInterruptionMessageReflectsPartialVideoAvailability() {
    #expect(
      RecordingInterruption(
        reason: .routeDisconnected,
        partialVideoURL: nil
      ).message == String.recordingInterruptedRouteDisconnected + " " + String.partialRecordingWasNotSaved
    )
    #expect(
      RecordingInterruption(
        reason: .routeDisconnected,
        partialVideoURL: URL(fileURLWithPath: "/tmp/partial.mov")
      ).message == String.recordingInterruptedRouteDisconnected + " " + String.partialRecordingWasSaved
    )
  }

}
