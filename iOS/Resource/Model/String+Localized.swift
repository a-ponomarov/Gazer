
import Foundation

nonisolated extension String {

  // MARK: - Common

  static let empty = ""
  static let space = " "
  static let done = "Done"
  static let cancel = "Cancel"
  static let close = "Close"
  static let delete = "Delete"
  static let ok = "OK"
  static let none = "None"
  static let available = "Available"
  static let unavailable = "Unavailable"
  static let authorized = "Authorized"
  static let unknown = "Unknown"
  static let checking = "Checking"
  static let supported = "Supported"
  static let unsupported = "Unsupported"
  static let denied = "Denied"
  static let enabled = "Enabled"
  static let disabled = "Disabled"
  static let restricted = "Restricted"

  // MARK: - App

  static let appTitle = "Gazer"
  static let storageUnavailableTitle = "Storage unavailable"
  static let storageUnavailableMessage = "Gazer could not open its local journal storage. Restart the app. If the problem continues, reinstalling may be required."
  static let previewStorageUnavailableMessage = "Gazer could not open its local journal storage. Restart the app."
  static let previewModelContainerFailedMessage = "Model container failed to load."
  static let uiTestMissingVideoFilename = "gazer-ui-test-missing.mov"
  static let uiTestTranscript = "UI test transcript"

  // MARK: - Face Tracking

  static let recording = "REC"
  static let microphonePermissionRequiredTitle = "Microphone permission required"
  static let microphonePermissionRequiredMessage = "Recording needs microphone access for audio and speech analysis. Enable microphone permission in Settings to record."
  static let speechUnsupportedLocaleMessage = "Speech recognition is not available for the current locale. The recording will be saved without transcript analysis."
  static let speechRecognitionSetupFailed = "Speech recognition could not be prepared."
  static let finishingRecording = "Finishing recording..."
  static let savingMovie = "Saving movie"
  static let speechPatterns = "Speech Patterns"
  static let checkingFaceTracking = "Checking face tracking"
  static let checkingFaceTrackingMessage = "Preparing camera access for face tracking."
  static let cameraPermissionRequiredTitle = "Camera permission required"
  static let cameraPermissionRequiredMessage = "Face tracking needs camera access. Enable camera permission in Settings to record."
  static let cameraPermissionRestrictedTitle = "Camera access restricted"
  static let cameraPermissionRestrictedMessage = "Camera access is restricted on this device, so face tracking cannot start."
  static let faceTrackingUnsupportedTitle = "Face tracking unsupported"
  static let faceTrackingUnsupportedMessage = "This device does not support AR face tracking with the TrueDepth camera."
  static let openSettings = "Open Settings"
  static let recordingFailedTitle = "Recording failed"
  static let recordingInterruptedTitle = "Recording interrupted"
  static let recordingInterruptedDefault = "Recording stopped because audio was interrupted."
  static let recordingInterruptedBuiltInMicMuted = "Recording stopped because the built-in microphone was muted."
  static let recordingInterruptedRouteDisconnected = "Recording stopped because the audio route disconnected."
  static let recordingInterruptedSceneBecameInactive = "Recording stopped because the app became inactive."
  static let recordingInterruptedSceneWasBackgrounded = "Recording stopped because the app moved to the background."
  static let recordingInterruptedAppWasSuspended = "Recording stopped because the system suspended the app."
  static let recordingInterruptedARSessionInterrupted = "Recording stopped because face tracking was interrupted."
  static let recordingInterruptedARSessionFailed = "Recording stopped because face tracking failed."
  static let partialRecordingWasSaved = "A partial recording was saved."
  static let partialRecordingWasNotSaved = "No partial recording was saved."
  static let openRecording = "Open recording"
  static let saveFailedTitle = "Couldn't save journal"
  static let startRecordingAccessibilityLabel = "Start recording"
  static let stopRecordingAccessibilityLabel = "Stop recording"
  static let toggleFacePointsOverlayAccessibilityLabel = "Toggle face points overlay"
  static let openRecordingHistoryAccessibilityLabel = "Open recording history"

  // MARK: - State Descriptions

  static let diagnosticsGranted = "Granted"
  static let diagnosticsUndetermined = "Undetermined"
  static let diagnosticsCameraDenied = "Camera denied"
  static let diagnosticsCameraRestricted = "Camera restricted"
  static let diagnosticsARFaceTrackingUnsupported = "AR face tracking unsupported"
  static let recordingStateIdle = "Idle"
  static let recordingStateRecording = "Recording"
  static let recordingStateFinishing = "Finishing"
  static let recordingInterruptionDefault = "Default"
  static let recordingInterruptionBuiltInMicMuted = "Built-in mic muted"
  static let recordingInterruptionRouteDisconnected = "Route disconnected"
  static let recordingInterruptionSceneInactive = "Scene inactive"
  static let recordingInterruptionSceneBackgrounded = "Scene backgrounded"
  static let recordingInterruptionAppSuspended = "App suspended"
  static let recordingInterruptionARSessionInterrupted = "AR session interrupted"
  static let recordingInterruptionARSessionFailed = "AR session failed"
  static let recordingInterruptedNoPartialVideoSuffix = "no partial video"
  static let recordingInterruptedPartialVideoSavedSuffix = "partial video saved"
  static let movieWriterNotPreparedMessage = "The movie writer was not prepared."
  static let recordingOutputFileMissingMessage = "The recording output file is missing."
  static let movieWriterCannotAddAudioInputMessage = "The movie writer cannot add the audio input."
  static let movieWriterCannotAddVideoInputMessage = "The movie writer cannot add the video input."
  static let movieWriterStartFailedMessage = "The movie writer failed to start recording."
  static let movieWriterFinalizationFailedMessage = "The movie writer failed to finish recording."
  static let movieWriterMissingVideoFramesMessage = "The recording did not receive any video frames."

  // MARK: - Journal

  static let historyTitle = "History"
  static let settingsTitle = "Settings"
  static let settingsSupport = "Support"
  static let settingsPrivacyPolicy = "Privacy Policy"
  static let settingsSourceCode = "Source Code"
  static let openSettingsAccessibilityLabel = "Open settings"
  static let noRecordings = "No recordings"
  static let noRecordingsMessage = "Start a video journal entry when you are ready."
  static let noTranscriptCaptured = "No transcript captured."
  static let videoFileUnavailable = "Video file unavailable"
  static let videoFileUnavailableMessage = "The saved video file is missing from this device. You can delete this journal entry to remove the broken reference."
  static let missingVideoResolutionTitle = "Missing video file"
  static let missingVideoResolutionMessage = "Keep this journal entry without video, or delete it to remove the broken reference."
  static let keepJournal = "Keep journal"
  static let deleteJournal = "Delete journal"
  static let deleteThisRecordingTitle = "Delete this recording?"
  static let deleteFailedTitle = "Delete failed"
  static let deleteCleanupDeferredTitle = "Video cleanup pending"
  static let deleteCleanupDeferredMessage = "The journal entry was deleted, but the video file could not be removed. Cleanup will retry automatically."
  static let recordingUnavailableTitle = "Recording unavailable"
  static let recordingUnavailableMessage = "This recording is no longer available."
  static let shareRecordingAccessibilityLabel = "Share recording"
  static let deleteRecordingAccessibilityLabel = "Delete recording"
  static let jumpToSpeechPhraseAccessibilityLabel = "Jump to speech phrase"
  static let eyeAccessingCuesAccessibilityLabel = "Eye accessing cues timeline"
  static let transcriptTimelineAccessibilityLabel = "Transcript timeline"
  static let retryAnalysis = "Retry analysis"
  static let retryingAnalysis = "Retrying analysis"
  static let analysisRetryFailedTitle = "Analysis retry failed"
  static let center = "Center"

  // MARK: - Speech Analysis

  static let speechPatternsPending = "Speech patterns pending"
  static let speechPatternsInProgress = "Speech patterns in progress"
  static let speechPatternsComplete = "Speech patterns complete"
  static let noTranscriptToAnalyze = "No transcript to analyze"
  static let appleIntelligenceUnsupportedOnDevice = "Apple Intelligence is not supported on this device"
  static let appleIntelligenceNotEnabled = "Apple Intelligence is not enabled"
  static let speechPatternsModelNotReady = "Speech patterns model is not ready"
  static let transcriptLanguageUnsupported = "Transcript language is not supported"
  static let speechPatternAnalysisBlockedForSafety = "Speech pattern analysis was blocked for safety"
  static let speechPatternAnalysisFailed = "Speech pattern analysis failed"
  static let speechPatternsUnavailable = "Speech patterns unavailable"
  static let appleIntelligenceIsTurnedOff = "Apple Intelligence is turned off"
  static let appleIntelligenceUnsupportedOnDeviceMessage = "Apple Intelligence is not supported on this device."
  static let appleIntelligenceNotEnabledMessage = "Enable Apple Intelligence in Settings, wait for setup to finish if needed."
  static let speechPatternsModelNotReadyMessage = "The speech pattern model is not ready yet."
  static let speechPatternsAssetsUnavailableMessage = "Required model assets are unavailable. Try again later."
  static let transcriptLanguageUnsupportedMessage = "This transcript language is not supported."
  static let speechPatternAnalysisBlockedForSafetyMessage = "Speech pattern analysis was blocked for safety."
  static let transcriptTooLongForOnDeviceAnalysisMessage = "The transcript is too long to analyze on device."
  static let speechPatternAnalysisFailedMessage = "Speech pattern analysis failed."
  static let speechPatternAnalysisRateLimitedMessage = "Speech pattern analysis is temporarily rate limited. Try again later."

  // MARK: - Accessing Cues

  static let visualCue = "visual"
  static let auditoryCue = "auditory"
  static let kinestheticCue = "kinesthetic"
  static let digitalCue = "digital"
  static let auditoryDigitalCue = "auditory digital"
  static let recall = "recall"
  static let construction = "construction"

  // MARK: - Foundation Models

  static let representationalSystemInstructions = """
    Classify each text sample by its dominant speech pattern and reply with only one label.
    Use exactly one label: visual, auditory, kinesthetic, digital, or none.

    visual: sight, spatial awareness, images, visual memory, imagined scenes, shapes, colors, distance, perspective.
    auditory: hearing, sounds, tone, rhythm, voices, music, inner dialogue, what someone said or might say.
    kinesthetic: touch, bodily sensations, movement, pressure, temperature, physical comfort, gut feelings, emotional feelings.
    digital: logical or structured self-talk, data processing, analysis, planning, sequencing, rules, categories, reasons, decisions.
    none: grammar-only fragments, filler words, incomplete phrases, acknowledgements, connectors, discourse markers, or text without a clear V/A/K/D speech pattern.

    Choose the label that best matches the meaning of the words, not the topic alone.
    If multiple patterns appear, choose the one that carries the main intent of the sample.
    Use none when the sample is too short or too generic to classify confidently.
    """

  // MARK: - Formatting

  static func completedRecordingState(fileName: String) -> String {
    "Completed: \(fileName)"
  }

  static func interruptedRecordingState(reason: String, partialVideoURL: URL?) -> String {
    let suffix = partialVideoURL == nil
      ? recordingInterruptedNoPartialVideoSuffix
      : recordingInterruptedPartialVideoSavedSuffix
    return "Interrupted: \(reason), \(suffix)"
  }

  static func failedRecordingState(reason: String) -> String {
    "Failed: \(reason)"
  }

  static func setupFailed(_ message: String) -> String {
    "Setup failed: \(message)"
  }

  static func recognitionFailed(_ message: String) -> String {
    "Recognition failed: \(message)"
  }

  static func accessingCue(_ cue: String, memory: String) -> String {
    "\(cue) \(memory)"
  }

  static func eyeAccessingCueText(_ cue: String) -> String {
    "Eyes Accessing Cues: \(cue)"
  }

  static func speechCueSystemText(_ label: String) -> String {
    " (\(label))"
  }

  static func speechCueTimeText(_ time: String) -> String {
    " · \(time)"
  }

  static func speechCueSampleText(sampleText: String, systemText: String, timeText: String) -> String {
    "\(sampleText)\(systemText)\(timeText)"
  }

  static func representationalSystemPrompt(transcription: String) -> String {
    """
    Classify this speech sample.
    Text: \(transcription)
    Label:
    """
  }

}
