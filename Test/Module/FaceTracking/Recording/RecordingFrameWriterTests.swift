
import CoreMedia
import CoreVideo
import Foundation
import Testing
@testable import Gazer

struct RecordingFrameWriterTests {

  @Test func startBeginsAcceptingFramesAndStartsMovieWriter() throws {
    let movieWriter = MovieWriterDouble()
    let frameWriter = RecordingFrameWriter(movieWriter: movieWriter)

    try frameWriter.start()

    #expect(frameWriter.isAcceptingFrames)
    #expect(movieWriter.didStart)
  }

  @Test func failedStartKeepsFrameAcceptanceDisabled() {
    let frameWriter = RecordingFrameWriter(
      movieWriter: MovieWriterDouble(startError: RecordingTestError.startFailed)
    )

    #expect(throws: RecordingTestError.startFailed) {
      try frameWriter.start()
    }
    #expect(!frameWriter.isAcceptingFrames)
  }

  @Test func stopAcceptingFramesDisablesFrameAcceptance() throws {
    let frameWriter = RecordingFrameWriter(movieWriter: MovieWriterDouble())

    try frameWriter.start()
    frameWriter.stopAcceptingFrames()

    #expect(!frameWriter.isAcceptingFrames)
  }

  @Test func finishReturnsMovieWriterURL() async throws {
    let outputURL = URL(fileURLWithPath: "/tmp/finished.mov")
    let frameWriter = RecordingFrameWriter(
      movieWriter: MovieWriterDouble(finishResult: .success(outputURL))
    )

    let finishedURL = try await frameWriter.finish()

    #expect(finishedURL == outputURL)
  }

  @Test func cancelCancelsMovieWriter() async throws {
    let movieWriter = MovieWriterDouble()
    let frameWriter = RecordingFrameWriter(movieWriter: movieWriter)

    frameWriter.cancel()
    try await Task.sleep(for: .milliseconds(10))

    #expect(movieWriter.didCancel)
  }

  @Test func timelineInterruptionRemovesSourceTimestampGapFromVideoFrames() throws {
    let movieWriter = MovieWriterDouble()
    let frameWriter = RecordingFrameWriter(movieWriter: movieWriter)
    let pixelBuffer = try makePixelBuffer()

    try frameWriter.start()
    frameWriter.appendVideo(timestamp: 10.0, capturedImage: pixelBuffer)
    frameWriter.appendVideo(timestamp: 10.1, capturedImage: pixelBuffer)
    frameWriter.beginTimelineInterruption()
    frameWriter.appendVideo(timestamp: 15.1, capturedImage: pixelBuffer)

    expectTimestamps(movieWriter.videoTimestamps, equalTo: [0.0, 0.1, 0.2])
  }

  @Test func timelineInterruptionRemovesSourceTimestampGapFromAudioSamples() throws {
    let movieWriter = MovieWriterDouble()
    let frameWriter = RecordingFrameWriter(movieWriter: movieWriter)
    let pixelBuffer = try makePixelBuffer()
    let sampleBuffer = try makeSampleBuffer()

    try frameWriter.start()
    frameWriter.appendVideo(timestamp: 10.0, capturedImage: pixelBuffer)
    frameWriter.appendVideo(timestamp: 10.1, capturedImage: pixelBuffer)
    frameWriter.beginTimelineInterruption()
    frameWriter.appendVideo(timestamp: 15.1, capturedImage: pixelBuffer)
    let recordingTimestamp = frameWriter.appendAudio(sampleBuffer: sampleBuffer, timestamp: 15.1)

    expectTimestamps(movieWriter.videoTimestamps, equalTo: [0.0, 0.1, 0.2])
    expectTimestamps(movieWriter.audioTimestamps, equalTo: [0.2])
    #expect(recordingTimestamp != nil)
    expectTimestamps([recordingTimestamp ?? -1], equalTo: [0.2])
  }

  @Test func repeatedTimelineInterruptionsDoNotUseInterruptionGapAsFrameDuration() throws {
    let movieWriter = MovieWriterDouble()
    let frameWriter = RecordingFrameWriter(movieWriter: movieWriter)
    let pixelBuffer = try makePixelBuffer()

    try frameWriter.start()
    frameWriter.appendVideo(timestamp: 10.0, capturedImage: pixelBuffer)
    frameWriter.appendVideo(timestamp: 10.1, capturedImage: pixelBuffer)
    frameWriter.beginTimelineInterruption()
    frameWriter.appendVideo(timestamp: 15.1, capturedImage: pixelBuffer)
    frameWriter.appendVideo(timestamp: 15.2, capturedImage: pixelBuffer)
    frameWriter.beginTimelineInterruption()
    frameWriter.appendVideo(timestamp: 20.2, capturedImage: pixelBuffer)

    expectTimestamps(movieWriter.videoTimestamps, equalTo: [0.0, 0.1, 0.2, 0.3, 0.4])
  }

  private func expectTimestamps(
    _ actualTimestamps: [TimeInterval],
    equalTo expectedTimestamps: [TimeInterval],
    tolerance: TimeInterval = 0.000_001
  ) {
    #expect(actualTimestamps.count == expectedTimestamps.count)

    for (actualTimestamp, expectedTimestamp) in zip(actualTimestamps, expectedTimestamps) {
      #expect(abs(actualTimestamp - expectedTimestamp) <= tolerance)
    }
  }

  private func makePixelBuffer() throws -> CVPixelBuffer {
    var pixelBuffer: CVPixelBuffer?
    let status = CVPixelBufferCreate(
      kCFAllocatorDefault,
      2,
      2,
      kCVPixelFormatType_32BGRA,
      nil,
      &pixelBuffer
    )

    #expect(status == kCVReturnSuccess)
    return try #require(pixelBuffer)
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
