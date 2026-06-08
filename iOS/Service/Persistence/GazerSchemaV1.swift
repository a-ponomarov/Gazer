
import Foundation
import SwiftData

enum GazerSchemaV1: VersionedSchema {

  static var versionIdentifier: Schema.Version {
    Schema.Version(1, 0, 0)
  }

  static var models: [any PersistentModel.Type] {
    [Journal.self]
  }

  @Model
  final class Journal {

    var id = UUID()
    var createdAt = Date()
    var duration: TimeInterval = 0
    var videoFilename = ""
    var transcript = ""
    var title: String?
    @Attribute(.externalStorage) var thumbnailData: Data?
    @Attribute(.externalStorage) var eyeCueSamplesData: Data?
    @Attribute(.externalStorage) var speechCueSamplesData: Data?
    var analysisStatusRawValue = AnalysisStatus.pending.rawValue
    var analysisFailureReasonRawValue: String?

    init(
      id: UUID = UUID(),
      createdAt: Date = Date(),
      duration: TimeInterval,
      videoFilename: String,
      transcript: String = "",
      title: String? = nil,
      thumbnailData: Data? = nil,
      eyeCueSamplesData: Data? = nil,
      speechCueSamplesData: Data? = nil,
      analysisStatus: AnalysisStatus = .pending,
      analysisFailureReason: RepresentationalSystemAnalysisError? = nil
    ) {
      self.id = id
      self.createdAt = createdAt
      self.duration = max(0, duration)
      self.videoFilename = videoFilename
      self.transcript = transcript
      self.title = title
      self.thumbnailData = thumbnailData
      self.eyeCueSamplesData = eyeCueSamplesData
      self.speechCueSamplesData = speechCueSamplesData
      updateAnalysis(status: analysisStatus, failureReason: analysisFailureReason)
    }

    var analysisStatus: AnalysisStatus {
      get {
        AnalysisStatus(rawValue: analysisStatusRawValue) ?? .pending
      }
      set {
        analysisStatusRawValue = newValue.rawValue
        if analysisFailureReason?.analysisStatus != newValue {
          analysisFailureReasonRawValue = nil
        }
      }
    }

    var analysisFailureReason: RepresentationalSystemAnalysisError? {
      get {
        guard let analysisFailureReasonRawValue else {
          return nil
        }

        return RepresentationalSystemAnalysisError(rawValue: analysisFailureReasonRawValue)
      }
      set {
        analysisFailureReasonRawValue = newValue?.rawValue
        if let newValue {
          analysisStatusRawValue = newValue.analysisStatus.rawValue
        }
      }
    }

    var canRetryAnalysis: Bool {
      analysisFailureReason?.isRetryable ?? false
    }

    func updateAnalysis(
      status: AnalysisStatus,
      failureReason: RepresentationalSystemAnalysisError?
    ) {
      if let failureReason {
        analysisStatusRawValue = failureReason.analysisStatus.rawValue
        analysisFailureReasonRawValue = failureReason.rawValue
      } else {
        analysisStatusRawValue = status.rawValue
        analysisFailureReasonRawValue = nil
      }
    }

    var videoURL: URL {
      FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        .appendingPathComponent(videoFilename)
    }

  }

  enum AnalysisStatus: String, Codable, CaseIterable {
    case pending
    case analyzing
    case completed
    case emptyTranscript
    case deviceNotEligible
    case appleIntelligenceNotEnabled
    case modelNotReady
    case unsupportedLanguage
    case safetyBlocked
    case generationFailed
    case unavailable
  }

}
