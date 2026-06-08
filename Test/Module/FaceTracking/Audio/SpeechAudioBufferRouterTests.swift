
import CoreMedia
import Testing
@testable import Gazer

struct SpeechAudioBufferRouterTests {

  @Test func routeAppendsAudioBufferWithoutMainActorHop() async throws {
    let speechRecognizer = await SpeechRecognizerDouble()
    let router = SpeechAudioBufferRouter(audioBufferAcceptor: speechRecognizer)
    let sampleBuffer = try makeSampleBuffer()

    router.route(sampleBuffer, recordingTimestamp: 1.25)

    #expect(speechRecognizer.appendedAudioSampleBufferCount == 1)
    #expect(speechRecognizer.appendedRecordingTimestamps == [1.25])
  }

  private func makeSampleBuffer() throws -> CMSampleBuffer {
    var sampleBuffer: CMSampleBuffer?
    let status = CMSampleBufferCreateReady(
      allocator: kCFAllocatorDefault,
      dataBuffer: nil,
      formatDescription: nil,
      sampleCount: 0,
      sampleTimingEntryCount: 0,
      sampleTimingArray: nil,
      sampleSizeEntryCount: 0,
      sampleSizeArray: nil,
      sampleBufferOut: &sampleBuffer
    )

    #expect(status == noErr)
    return try #require(sampleBuffer)
  }

}
