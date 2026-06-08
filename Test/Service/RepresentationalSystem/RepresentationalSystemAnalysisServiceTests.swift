
import Testing
@testable import Gazer

@MainActor
struct RepresentationalSystemAnalysisServiceTests {

  @Test func emptyTranscriptionReturnsEmptyTranscriptStatus() async {
    let reader = RepresentationalSystemReaderDouble()
    let service = RepresentationalSystemAnalysisService(reader: reader)

    let result = await service.analyze(
      transcription: "   ",
      speechCueSamples: [],
      speechRecognitionError: nil
    )

    #expect(result.status == .emptyTranscript)
    #expect(result.failureReason == nil)
    #expect(result.speechCueSamples.isEmpty)
    #expect(!reader.didRead)
  }

  @Test func emptyTranscriptionWithSpeechErrorReturnsUnavailableStatus() async {
    let service = RepresentationalSystemAnalysisService(reader: RepresentationalSystemReaderDouble())

    let result = await service.analyze(
      transcription: "",
      speechCueSamples: [],
      speechRecognitionError: "Speech failed"
    )

    #expect(result.status == .unavailable)
    #expect(result.failureReason == nil)
  }

  @Test func readerAvailabilityErrorMapsToFailureStatus() async {
    let reader = RepresentationalSystemReaderDouble(availabilityError: .modelNotReady)
    let service = RepresentationalSystemAnalysisService(reader: reader)

    let result = await service.analyze(
      transcription: "I see it",
      speechCueSamples: [],
      speechRecognitionError: nil
    )

    #expect(result.status == .modelNotReady)
    #expect(result.failureReason == .modelNotReady)
    #expect(!reader.didRead)
  }

  @Test func classifiedSamplesReturnCompletedStatus() async {
    let classifiedSamples = [
      SpeechCueSample(
        text: "see",
        startTime: 0,
        duration: 1,
        representationalSystem: .visual
      )
    ]
    let reader = RepresentationalSystemReaderDouble(speechCueSamples: classifiedSamples)
    let service = RepresentationalSystemAnalysisService(reader: reader)

    let result = await service.analyze(
      transcription: "I see it",
      speechCueSamples: [],
      speechRecognitionError: nil
    )

    #expect(result.status == .completed)
    #expect(result.failureReason == nil)
    #expect(result.speechCueSamples == classifiedSamples)
    #expect(reader.didRead)
  }

  @Test func unclassifiedSamplesReturnUnavailableStatus() async {
    let speechCueSamples = [SpeechCueSample(text: "word", startTime: 0, duration: 1)]
    let reader = RepresentationalSystemReaderDouble(speechCueSamples: speechCueSamples)
    let service = RepresentationalSystemAnalysisService(reader: reader)

    let result = await service.analyze(
      transcription: "word",
      speechCueSamples: [],
      speechRecognitionError: nil
    )

    #expect(result.status == .unavailable)
    #expect(result.failureReason == nil)
    #expect(result.speechCueSamples == speechCueSamples)
  }

}
