
import Testing
@testable import Gazer

@MainActor
struct CueSampleCodingTests {

  @Test func eyeCueSamplesRoundTripThroughJSON() {
    let samples = [
      EyeCueSample(timeInterval: -1, direction: .straight),
      EyeCueSample(timeInterval: 1.25, direction: .upRight),
      EyeCueSample(timeInterval: 2.5, direction: .downLeft)
    ]

    let decodedSamples = [EyeCueSample].decoded(from: samples.encodedData)

    #expect(decodedSamples == samples)
    #expect(decodedSamples[0].timeInterval == 0)
    #expect(decodedSamples[1].direction == .upRight)
    #expect(decodedSamples[2].direction == .downLeft)
  }

  @Test func speechCueSamplesRoundTripThroughJSON() {
    let samples = [
      SpeechCueSample(
        text: "I see the shape",
        startTime: -1,
        duration: 1.5,
        confidence: 0.8,
        representationalSystem: .visual
      ),
      SpeechCueSample(
        text: "That sounds right",
        startTime: 2,
        duration: -3,
        confidence: nil,
        representationalSystem: .auditory
      )
    ]

    let decodedSamples = [SpeechCueSample].decoded(from: samples.encodedData)

    #expect(decodedSamples == samples)
    #expect(decodedSamples[0].startTime == 0)
    #expect(decodedSamples[0].representationalSystem == .visual)
    #expect(decodedSamples[1].duration == 0)
    #expect(decodedSamples[1].representationalSystem == .auditory)
  }

}
