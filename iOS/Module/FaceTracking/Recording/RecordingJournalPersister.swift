
import Foundation

struct RecordingJournalSnapshot {

  let duration: TimeInterval
  let videoURL: URL
  let transcript: String
  let eyeCueSamples: [EyeCueSample]
  let speechCueSamples: [SpeechCueSample]
  let analysisStatus: GazerSchemaV1.AnalysisStatus
  let analysisFailureReason: RepresentationalSystemAnalysisError?

}

@MainActor
final class RecordingJournalPersister {

  init(
    journalSaver: (any JournalSaving)?,
    videoThumbnailGenerator: any VideoThumbnailGenerating
  ) {
    self.journalSaver = journalSaver
    self.videoThumbnailGenerator = videoThumbnailGenerator
  }

  func reset() {
    persistedVideoURL = nil
  }

  @discardableResult
  func persistIfNeeded(snapshot: RecordingJournalSnapshot) async throws -> UUID? {
    guard let journalSaver else {
      return nil
    }

    guard persistedVideoURL != snapshot.videoURL else {
      return nil
    }

    let thumbnailData = await videoThumbnailGenerator.makeThumbnailData(for: snapshot.videoURL)
    let journal = try journalSaver.saveJournal(
      duration: snapshot.duration,
      videoURL: snapshot.videoURL,
      transcript: snapshot.transcript,
      thumbnailData: thumbnailData,
      eyeCueSamples: snapshot.eyeCueSamples,
      speechCueSamples: snapshot.speechCueSamples,
      analysisStatus: snapshot.analysisStatus,
      analysisFailureReason: snapshot.analysisFailureReason
    )
    persistedVideoURL = snapshot.videoURL
    return journal.id
  }

  private let journalSaver: (any JournalSaving)?
  private let videoThumbnailGenerator: any VideoThumbnailGenerating
  private var persistedVideoURL: URL?

}
