# Gazer

Gazer is an iOS app for recording face-tracking sessions and reviewing how eye movement, speech, and language patterns line up over time.

The app captures an ARKit face-tracking video stream, microphone audio, eye accessing cues, speech transcription, and NLP-based speech-pattern classifications. Completed sessions are saved to a SwiftData journal with the video, transcript, timeline samples, thumbnail, and analysis status.

## Core Capabilities

- Records square H.264 `.mov` sessions from the ARKit camera stream with synchronized audio.
- Extracts eye look direction from `ARFaceAnchor` blend shapes and samples eye accessing cues during recording.
- Streams microphone audio into Apple Speech APIs for progressive, time-indexed transcription.
- Builds speech cue samples with text, start time, duration, and transcription confidence.
- Uses Foundation Models and Apple Intelligence availability checks to classify speech fragments into representational systems.
- Stores journal entries in SwiftData and keeps larger binary payloads in external storage.
- Replays saved sessions with synchronized video, eye cue timeline, and transcript timeline.

## Recording Architecture

The recording path is designed around real-time ARKit and audio workloads. ARKit callbacks are routed through a dedicated user-initiated delegate queue, while UI state remains on the main actor. Audio is split into two consumers: the movie writer for persisted media and the speech pipeline for recognition.

```mermaid
flowchart TD
  subgraph ARKit["ARKit session delegate queue"]
    FaceAnchor["ARFaceAnchor blend shapes"]
    VideoFrame["CVPixelBuffer camera frame"]
    AudioSample["CMSampleBuffer microphone audio"]
    Router["FaceTrackingSessionRouter"]
  end

  subgraph MainActor["MainActor presentation and workflow state"]
    ViewModel["FaceTrackingViewModel"]
    Workflow["RecordingWorkflowCoordinator"]
    EyeSampler["EyeCueSampler"]
    Duration["RecordingDurationTracker"]
  end

  subgraph WriterQueue["RecordingFrameWriter delegate queue"]
    FrameWriter["RecordingFrameWriter"]
    TimestampNormalizer["RecordingTimestampNormalizer"]
    MovieWriter["MovieWriter / AVAssetWriter"]
  end

  subgraph SpeechActor["SpeechAudioPipeline actor"]
    AudioStream["AsyncStream retained audio buffers"]
    Converter["AVAudioConverter"]
    Analyzer["SpeechAnalyzer + SpeechTranscriber"]
    SpeechSamples["SpeechCueSample timeline"]
  end

  FaceAnchor --> Router
  VideoFrame --> Router
  AudioSample --> Router

  Router -->|eye look| ViewModel
  ViewModel --> Workflow
  Workflow --> EyeSampler
  Workflow --> Duration

  Router -->|video frames| FrameWriter
  Router -->|audio samples| FrameWriter
  FrameWriter --> TimestampNormalizer
  TimestampNormalizer --> MovieWriter

  Router -->|audio samples + recording timestamp| AudioStream
  AudioStream --> Converter
  Converter --> Analyzer
  Analyzer --> SpeechSamples
  SpeechSamples --> ViewModel
```

### Movie Writing

`RecordingFrameWriter` owns the write gate and timestamp normalization. It starts and finishes `MovieWriter` on the AR session delegate queue, uses an `OSAllocatedUnfairLock` to guard frame acceptance, and converts source timestamps into a contiguous recording timeline.

`MovieWriter` wraps `AVAssetWriter` with real-time audio and video inputs. Video frames are cropped to a centered square, rendered through Core Image into a 1080 x 1080 pixel buffer, encoded as H.264, and rotated for the final movie orientation. Audio sample buffers are retimed to the same recording timeline before being appended to the audio input.

Timeline interruptions are handled explicitly: when ARKit reports an interruption, the timestamp normalizer records the last source timestamp and subtracts the interruption gap after the session resumes. This keeps the saved movie, eye samples, and speech samples aligned to the same recording clock.

### Eye Cue Sampling

`ARFaceAnchor+EyeLook` derives an `EyeLook` value from ARKit blend shapes:

- Up and down use averaged left/right blend shape values.
- Left and right use the inward eye look blend shapes.
- `EyeLook` maps the strongest signal into an `EyeDirection`.

During an active recording, `RecordingWorkflowCoordinator` asks `EyeCueSampler` to record samples at a fixed interval. Each `EyeCueSample` stores the recording-relative timestamp and direction so the journal detail screen can align eye cues with video playback and transcript segments.

### Speech Recognition Pipeline

`SpeechRecognizer` is a main-actor observable facade. The heavy audio and recognition work lives in `SpeechAudioPipeline`, an actor that owns the speech analyzer, transcriber, audio conversion, and pipeline lifecycle.

```mermaid
sequenceDiagram
  participant AR as ARSession audio callback
  participant VM as FaceTrackingViewModel
  participant FW as RecordingFrameWriter
  participant SP as SpeechAudioPipeline actor
  participant ST as SpeechTranscriber
  participant UI as SwiftUI state

  AR->>VM: CMSampleBuffer + source timestamp
  VM->>FW: append audio for movie
  FW-->>VM: normalized recording timestamp
  VM->>SP: append retained audio buffer
  SP->>SP: convert CMSampleBuffer to AVAudioPCMBuffer
  SP->>ST: yield AnalyzerInput
  ST-->>SP: partial/final transcription results
  SP-->>UI: AsyncStream pipeline events
  UI->>UI: update transcript and SpeechCueSample timeline
```

The pipeline uses `AsyncStream` for both incoming audio buffers and outgoing recognition events. `RetainedAudioSampleBuffer` keeps Core Media buffers alive while they cross concurrency boundaries. Final transcription runs are converted into `SpeechCueSample` values using Apple Speech time ranges, which lets playback jump to the moment a spoken fragment occurred.

## NLP and Representational Systems

Gazer treats the transcript as a timeline of speech fragments rather than one opaque block of text. After speech recognition produces `SpeechCueSample` values, the app can classify each fragment into a representational system:

- `visual`
- `auditory`
- `kinesthetic`
- `digital`
- no classification

The classification layer is intentionally separate from speech recognition. `RepresentationalSystemAnalysisService` validates the transcript and current model availability, then delegates classification to `RepresentationalSystemReader`.

`RepresentationalSystemReader` uses `SystemLanguageModel.default` through Foundation Models. It creates a `LanguageModelSession` with app-specific instructions and asks the model to generate a structured `@Generable` value. This keeps the output constrained to the app's domain enum instead of parsing free-form prose.

Foundation Models availability is part of the user-facing analysis state. The app distinguishes cases such as an ineligible device, Apple Intelligence being disabled, model download/readiness, unsupported language, safety blocks, generation failures, and generic unavailability. Journal entries can keep their transcript and raw speech cue timeline even when NLP analysis is unavailable or retryable later.

## Journal Flow

```mermaid
flowchart TD
  CompletedMovie["Completed .mov URL"]
  Transcript["Transcript"]
  EyeSamples["EyeCueSample array"]
  SpeechSamples["SpeechCueSample array"]
  Thumbnail["VideoThumbnailGenerator"]
  Persister["RecordingJournalPersister"]
  SwiftData["SwiftData Journal"]
  Detail["JournalDetailView"]
  Analysis["RepresentationalSystemAnalysisService"]

  CompletedMovie --> Thumbnail
  CompletedMovie --> Persister
  Transcript --> Persister
  EyeSamples --> Persister
  SpeechSamples --> Persister
  Thumbnail --> Persister
  Persister --> SwiftData
  SwiftData --> Detail
  Detail --> Analysis
  Analysis --> SwiftData
```

A saved `Journal` contains the session duration, video filename, transcript, optional title, thumbnail data, encoded eye cue samples, encoded speech cue samples, analysis status, and analysis failure reason. The video file lives in the app's documents directory, while SwiftData stores the searchable metadata and encoded timelines.

## Architecture

Gazer follows a composition-root architecture:

- `GazerApp` creates the SwiftData `ModelContainer` and injects root dependencies.
- `AppContainer` constructs long-lived services and feature view models.
- `AppCoordinator` owns navigation to the journal list and journal detail screens.
- `Module` contains user-facing flows such as `FaceTracking` and `Journal`.
- `Service` contains side-effecting systems such as recording, speech, persistence, thumbnails, and Foundation Models analysis.
- `Model` contains domain values such as `EyeLook`, `EyeDirection`, `EyeCueSample`, `SpeechCueSample`, and `RepresentationalSystem`.

The app uses SwiftUI, Observation, Swift Concurrency, SwiftData, ARKit, AVFoundation, Speech, and FoundationModels. Combine is avoided in favor of actors, async/await, tasks, and async streams.

## Project Structure

```text
Gazer/
  iOS/                              Application target: Gazer
    Extension/                      ARKit and utility extensions
    Model/                          Domain values and codable timeline samples
    Module/
      FaceTracking/
        Audio/                      Audio interruption and microphone readiness routing
        Components/                 Face-tracking UI controls and overlays
        EyeCue/                     Eye accessing cue sampling
        Recording/                  Recording state, frame writing, finalization, persistence handoff
        Session/                    ARKit availability, lifecycle, and session routing
        UITesting/                  Debug-only UI test override actions
        FaceTrackingView.swift      Live recording screen
        FaceTrackingViewModel.swift Recording-facing presentation and workflow state
      Journal/
        Actions/                    Delete and analysis retry coordinators
        Components/                 Journal list UI components
        Detail/                     Playback, timeline strips, loader, and detail view model
        JournalView.swift           Saved recording list
        JournalViewModel.swift      Journal list state and persistence reads
    Resource/                       Assets, colors, fonts, strings, layout, logging
    Service/
      Persistence/                  SwiftData schema, migration, journal read/write/delete/update services
      Recording/                    AVAssetWriter movie output and thumbnail generation
      RepresentationalSystem/       Foundation Models NLP analysis
      Speech/                       Speech recognition facade and actor-isolated audio pipeline
    View/                           Reusable SwiftUI views
    AppContainer.swift              Composition root
    AppCoordinator.swift            Navigation state
    GazerApp.swift                  App entry point

  Test/                             Unit test target: Test
    Extension/                      Utility extension tests
    Model/                          Domain model and coding tests
    Module/
      FaceTracking/
        Audio/                      Audio router and permission tests
        Recording/                  Recording workflow, state, timestamps, finalization, persistence tests
        Session/                    AR session availability, lifecycle, and router tests
        UITesting/                  UI test override coordinator tests
      Journal/
        Actions/                    Delete and analysis retry tests
        Detail/                     Detail loader, playback, and view model tests
    Service/
      Persistence/                  SwiftData and journal persistence tests
      RepresentationalSystem/       Foundation Models analysis state and service tests
    Support/                        Test doubles, persistence harnesses, and fixtures

  UITest/                           UI test target: UITest
    UITest.swift                    XCUI tests for permissions, unsupported devices, missing video, analysis status

  TestPlan.xctestplan               Test plan including Test and UITest targets
  CODE_STYLE.md                     Swift, architecture, and project organization rules
  README.md
```

## Runtime Requirements

The recording experience requires a real iOS device with ARKit face tracking support, camera access, and microphone access. Speech transcription depends on Apple Speech support for the current locale and may need downloadable speech assets. NLP classification depends on Foundation Models availability, which requires Apple Intelligence support, Apple Intelligence enabled in Settings, and a ready on-device model.

## Testing

The test target covers the most failure-prone boundaries: model coding, eye look interpretation, audio interruption routing, speech audio routing, recording state transitions, frame writing, finalization, journal persistence, deletion, retry behavior, and playback coordination.

Use the active Xcode scheme and `TestPlan.xctestplan` to run the test suite.
