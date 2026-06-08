
import AVFoundation
import CoreMedia
import Foundation
import os
import Speech

enum SpeechRecognitionPipelineEvent: Sendable {
  case availabilityChanged(SpeechRecognitionAvailability)
  case partialTranscription(String)
  case finalTranscription(text: String, samples: [SpeechCueSample])
  case recognitionFailed(String)
}

actor SpeechAudioPipeline {

  nonisolated let events: AsyncStream<SpeechRecognitionPipelineEvent>

  private let eventContinuation: AsyncStream<SpeechRecognitionPipelineEvent>.Continuation
  private nonisolated let audioContinuation: AsyncStream<RetainedAudioSampleBuffer>.Continuation
  private var transcriber: SpeechTranscriber?
  private var analyzer: SpeechAnalyzer?
  private var inputBuilder: AsyncStream<AnalyzerInput>.Continuation?
  private var analyzerFormat: AVAudioFormat?
  private var recognizerTask: Task<Void, Never>?
  private var configurationTask: Task<Void, Never>?
  private var bufferConverter = SpeechAudioBufferConverter()
  private var pipelineID = 0
  private var currentPipelineRecordingStartTime: TimeInterval?

  init() {
    let eventStream = AsyncStream.makeStream(of: SpeechRecognitionPipelineEvent.self)
    let audioStream = AsyncStream.makeStream(of: RetainedAudioSampleBuffer.self)
    self.events = eventStream.stream
    self.eventContinuation = eventStream.continuation
    self.audioContinuation = audioStream.continuation
    Task { [weak self, audioSamples = audioStream.stream] in
      for await sampleBuffer in audioSamples {
        await self?.append(sampleBuffer)
      }
    }
  }

  var isConfigured: Bool {
    analyzer != nil
  }

  func prepareForRecording() async {
    if analyzer != nil {
      eventContinuation.yield(.availabilityChanged(.available))
      return
    }

    await configureSpeechPipelineIfNeeded()
  }

  func finishRecordingTimeline() async {
    inputBuilder?.finish()
    inputBuilder = nil

    do {
      try await analyzer?.finalizeAndFinishThroughEndOfInput()
    } catch is CancellationError {
      // The analyzer can finish early when input is already closed.
    } catch {
      AppLog.speech.error("Speech analyzer finalization failed: \(error.localizedDescription, privacy: .public)")
      eventContinuation.yield(.recognitionFailed(error.localizedDescription))
    }

    resetPipeline()
  }

  func recoverAfterInterruption() async {
    resetPipeline()
    await configureSpeechPipelineIfNeeded()
  }

  nonisolated func append(_ sampleBuffer: CMSampleBuffer, recordingTimestamp: TimeInterval) {
    audioContinuation.yield(
      RetainedAudioSampleBuffer(
        sampleBuffer,
        recordingTimestamp: recordingTimestamp
      )
    )
  }

  private func append(_ sampleBuffer: RetainedAudioSampleBuffer) {
    guard let inputBuilder, let analyzerFormat else {
      return
    }

    guard let pcmBuffer = Self.makePCMBuffer(from: sampleBuffer.value) else {
      return
    }

    if currentPipelineRecordingStartTime == nil {
      currentPipelineRecordingStartTime = sampleBuffer.recordingTimestamp
    }

    do {
      let convertedBuffer = try bufferConverter.convertBuffer(pcmBuffer, to: analyzerFormat)
      inputBuilder.yield(AnalyzerInput(buffer: convertedBuffer))
    } catch {
      AppLog.speech.error("Speech audio buffer conversion failed: \(error.localizedDescription, privacy: .public)")
      eventContinuation.yield(.recognitionFailed(error.localizedDescription))
    }
  }

  func resetPipeline() {
    pipelineID += 1
    inputBuilder?.finish()
    inputBuilder = nil
    recognizerTask?.cancel()
    recognizerTask = nil
    analyzer = nil
    transcriber = nil
    analyzerFormat = nil
    bufferConverter.reset()
    currentPipelineRecordingStartTime = nil
  }

  private func configureSpeechPipelineIfNeeded() async {
    if analyzer != nil {
      eventContinuation.yield(.availabilityChanged(.available))
      return
    }

    if let configurationTask {
      await configurationTask.value
      return
    }

    let task = Task { [weak self] in
      guard let self else {
        return
      }

      await self.configureSpeechPipeline()
    }
    configurationTask = task
    await task.value
    configurationTask = nil
  }

  private func configureSpeechPipeline() async {
    resetPipeline()
    let pipelineID = pipelineID
    eventContinuation.yield(.availabilityChanged(.checking))

    do {
      guard let locale = await SpeechTranscriber.supportedLocale(equivalentTo: Locale.current) else {
        guard self.pipelineID == pipelineID else {
          return
        }

        AppLog.speech.warning("Speech transcriber does not support current locale: \(Locale.current.identifier, privacy: .public)")
        eventContinuation.yield(.availabilityChanged(.unsupportedLocale))
        return
      }

      let transcriber = SpeechTranscriber(locale: locale, preset: .timeIndexedProgressiveTranscription)
      self.transcriber = transcriber

      if let installRequest = try await AssetInventory.assetInstallationRequest(supporting: [transcriber]) {
        try await installRequest.downloadAndInstall()
      }
      guard self.pipelineID == pipelineID else {
        return
      }

      analyzerFormat = await SpeechAnalyzer.bestAvailableAudioFormat(compatibleWith: [transcriber])
      guard self.pipelineID == pipelineID else {
        return
      }

      let (inputSequence, inputBuilder) = AsyncStream.makeStream(of: AnalyzerInput.self)
      self.inputBuilder = inputBuilder

      let analyzer = SpeechAnalyzer(modules: [transcriber])
      self.analyzer = analyzer

      recognizerTask = Task { [weak self, transcriber, pipelineID] in
        do {
          for try await result in transcriber.results {
            let text = String(result.text.characters)
            let event: SpeechRecognitionPipelineEvent
            if result.isFinal {
              let recordingStartTime = await self?.recordingStartTime(ifCurrent: pipelineID) ?? 0
              event = .finalTranscription(
                text: text,
                samples: SpeechAudioPipeline.speechCueSamples(
                  from: result.text,
                  recordingStartTime: recordingStartTime
                )
              )
            } else {
              event = .partialTranscription(text)
            }

            await self?.publish(event, ifCurrent: pipelineID)
          }
        } catch is CancellationError {
        } catch {
          AppLog.speech.error("Speech transcription stream failed: \(error.localizedDescription, privacy: .public)")
          await self?.publish(.recognitionFailed(error.localizedDescription), ifCurrent: pipelineID)
        }
      }

      try await analyzer.start(inputSequence: inputSequence)
      guard self.pipelineID == pipelineID else {
        return
      }

      eventContinuation.yield(.availabilityChanged(.available))
    } catch {
      guard self.pipelineID == pipelineID else {
        return
      }

      AppLog.speech.error("Speech recognition setup failed: \(error.localizedDescription, privacy: .public)")
      eventContinuation.yield(.availabilityChanged(.setupFailed(error.localizedDescription)))
    }
  }

  private func publish(_ event: SpeechRecognitionPipelineEvent, ifCurrent pipelineID: Int) {
    guard self.pipelineID == pipelineID else {
      return
    }

    eventContinuation.yield(event)
  }

  private func recordingStartTime(ifCurrent pipelineID: Int) -> TimeInterval? {
    guard self.pipelineID == pipelineID else {
      return nil
    }

    return currentPipelineRecordingStartTime
  }

  private static func speechCueSamples(
    from attributedText: AttributedString,
    recordingStartTime: TimeInterval
  ) -> [SpeechCueSample] {
    var samples: [SpeechCueSample] = []

    for run in attributedText.runs {
      guard let timeRange = run.audioTimeRange else {
        continue
      }

      let text = String(attributedText[run.range].characters)
        .trimmingCharacters(in: .whitespacesAndNewlines)
      guard !text.isEmpty else {
        continue
      }

      samples.append(
        SpeechCueSample(
          text: text,
          startTime: recordingStartTime + timeRange.start.seconds,
          duration: timeRange.duration.seconds,
          confidence: run.transcriptionConfidence
        )
      )
    }

    return samples
  }

  private static func makePCMBuffer(from sampleBuffer: CMSampleBuffer) -> AVAudioPCMBuffer? {
    guard let formatDescription = CMSampleBufferGetFormatDescription(sampleBuffer),
          let streamDescription = CMAudioFormatDescriptionGetStreamBasicDescription(formatDescription) else {
      return nil
    }

    var streamDescriptionCopy = streamDescription.pointee
    guard let format = AVAudioFormat(streamDescription: &streamDescriptionCopy) else {
      return nil
    }

    let frameCount = AVAudioFrameCount(CMSampleBufferGetNumSamples(sampleBuffer))
    guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else {
      return nil
    }

    buffer.frameLength = frameCount

    guard CMSampleBufferCopyPCMDataIntoAudioBufferList(
      sampleBuffer,
      at: 0,
      frameCount: Int32(frameCount),
      into: buffer.mutableAudioBufferList
    ) == noErr else {
      return nil
    }

    return buffer
  }

}

nonisolated private final class RetainedAudioSampleBuffer: @unchecked Sendable {

  let value: CMSampleBuffer
  let recordingTimestamp: TimeInterval

  init(_ value: CMSampleBuffer, recordingTimestamp: TimeInterval) {
    self.value = value
    self.recordingTimestamp = recordingTimestamp
    _ = Unmanaged.passUnretained(value).retain()
  }

  deinit {
    Unmanaged.passUnretained(value).release()
  }

}

nonisolated private final class SpeechAudioBufferConverter {

  private var converter: AVAudioConverter?

  func convertBuffer(_ buffer: AVAudioPCMBuffer, to format: AVAudioFormat) throws -> AVAudioPCMBuffer {
    guard buffer.format != format else {
      return buffer
    }

    if converter == nil || converter?.outputFormat != format {
      converter = AVAudioConverter(from: buffer.format, to: format)
      converter?.primeMethod = .none
    }

    guard let converter else {
      throw ConversionError.failedToCreateConverter
    }

    let ratio = converter.outputFormat.sampleRate / converter.inputFormat.sampleRate
    let frameCapacity = AVAudioFrameCount((Double(buffer.frameLength) * ratio).rounded(.up))
    guard let outputBuffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCapacity) else {
      throw ConversionError.failedToCreateBuffer
    }

    var nsError: NSError?
    let inputBuffer = UnsafeSendable(buffer)
    let processed = OSAllocatedUnfairLock(initialState: false)
    let status = converter.convert(to: outputBuffer, error: &nsError) { _, inputStatus in
      let isProcessed = processed.withLock { current -> Bool in
        let previous = current
        current = true
        return previous
      }
      inputStatus.pointee = isProcessed ? .noDataNow : .haveData
      return isProcessed ? nil : inputBuffer.value
    }

    guard status != .error else {
      throw ConversionError.conversionFailed(nsError)
    }

    return outputBuffer
  }

  func reset() {
    converter = nil
  }

  enum ConversionError: Error {
    case failedToCreateConverter
    case failedToCreateBuffer
    case conversionFailed(NSError?)
  }

}
