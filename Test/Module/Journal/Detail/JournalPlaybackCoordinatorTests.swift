
import Foundation
import Testing
@testable import Gazer

@MainActor
struct JournalPlaybackCoordinatorTests {

  @Test func loadTimelineSamplesDecodesSamplesAndProjectsInitialMetrics() {
    let eyeSamples = [
      EyeCueSample(timeInterval: 0, direction: .upRight),
      EyeCueSample(timeInterval: 2, direction: .downLeft)
    ]
    let speechSamples = [
      SpeechCueSample(
        text: "see",
        startTime: 0,
        duration: 1,
        representationalSystem: .visual
      )
    ]
    let coordinator = JournalPlaybackCoordinator(
      journal: makeJournal(eyeCueSamples: eyeSamples, speechCueSamples: speechSamples)
    )

    coordinator.loadTimelineSamples()

    #expect(coordinator.eyeCueSamples == eyeSamples)
    #expect(coordinator.speechCueSamples == speechSamples)
    #expect(coordinator.playbackEyeLook.direction == .upRight)
    #expect(coordinator.playbackSpeechCueSample == speechSamples[0])
    #expect(coordinator.hasPlaybackMetrics)
  }

  @Test func seekClampsPlaybackTimeAndProjectsLatestEligibleSamples() async throws {
    let videoFilename = "journal-playback-\(UUID().uuidString).mov"
    let journal = makeJournal(
      duration: 4,
      videoFilename: videoFilename,
      eyeCueSamples: [
        EyeCueSample(timeInterval: 0, direction: .straight),
        EyeCueSample(timeInterval: 1, direction: .upLeft),
        EyeCueSample(timeInterval: 3, direction: .downRight)
      ],
      speechCueSamples: [
        SpeechCueSample(text: "first", startTime: 0, duration: 1),
        SpeechCueSample(text: "second", startTime: 2, duration: 1)
      ]
    )
    try Data([0, 1, 2, 3]).write(to: journal.videoURL)
    defer { try? FileManager.default.removeItem(at: journal.videoURL) }
    let coordinator = JournalPlaybackCoordinator(
      journal: journal
    )

    coordinator.loadTimelineSamples()
    await coordinator.loadVideoDuration()
    coordinator.seek(to: 2.5)

    #expect(coordinator.currentPlaybackTime == 2.5)
    #expect(coordinator.playbackEyeLook.direction == .upLeft)
    #expect(coordinator.playbackSpeechCueSample?.text == "second")
  }

  @Test func seekUsesDefaultUpperBoundBeforeDurationLoads() {
    let coordinator = JournalPlaybackCoordinator(journal: makeJournal())

    coordinator.loadTimelineSamples()
    coordinator.seek(to: 8)

    #expect(coordinator.currentPlaybackTime == 0.1)
  }

  @Test func eyeCueSampleForSpeechCueUsesSpeechStartTime() {
    let coordinator = JournalPlaybackCoordinator(
      journal: makeJournal(
        eyeCueSamples: [
          EyeCueSample(timeInterval: 0, direction: .straight),
          EyeCueSample(timeInterval: 0.8, direction: .upLeft),
          EyeCueSample(timeInterval: 1.8, direction: .downRight)
        ],
        speechCueSamples: [
          SpeechCueSample(text: "first", startTime: 0.1, duration: 0.3),
          SpeechCueSample(text: "second", startTime: 1.1, duration: 0.3),
          SpeechCueSample(text: "third", startTime: 2.1, duration: 0.3)
        ]
      )
    )

    coordinator.loadTimelineSamples()

    #expect(coordinator.eyeCueSample(forSpeechCueSampleAt: 0)?.direction == .straight)
    #expect(coordinator.eyeCueSample(forSpeechCueSampleAt: 1)?.direction == .upLeft)
    #expect(coordinator.eyeCueSample(forSpeechCueSampleAt: 2)?.direction == .downRight)
    #expect(coordinator.eyeCueSample(forSpeechCueSampleAt: 3) == nil)
  }

  @Test func replaceSpeechCueSamplesUpdatesProjectedSpeechMetric() {
    let coordinator = JournalPlaybackCoordinator(journal: makeJournal())
    let analyzedSamples = [
      SpeechCueSample(
        text: "analyzed",
        startTime: 0,
        duration: 1,
        representationalSystem: .auditory
      )
    ]

    coordinator.loadTimelineSamples()
    coordinator.replaceSpeechCueSamples(analyzedSamples)

    #expect(coordinator.speechCueSamples == analyzedSamples)
    #expect(coordinator.playbackSpeechCueSample == analyzedSamples[0])
  }

  @Test func sliderEditingStateCanBeginAndEnd() {
    let coordinator = JournalPlaybackCoordinator(journal: makeJournal())

    coordinator.beginSliderEditing()
    #expect(coordinator.isSliderEditing)

    coordinator.endSliderEditing()
    #expect(!coordinator.isSliderEditing)
  }

  private func makeJournal(
    duration: TimeInterval = 3,
    videoFilename: String = "journal-playback-tests.mov",
    eyeCueSamples: [EyeCueSample] = [],
    speechCueSamples: [SpeechCueSample] = []
  ) -> GazerSchemaV1.Journal {
    GazerSchemaV1.Journal(
      duration: duration,
      videoFilename: videoFilename,
      eyeCueSamplesData: eyeCueSamples.encodedData,
      speechCueSamplesData: speechCueSamples.encodedData
    )
  }

}
