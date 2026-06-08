
import CoreMedia
import Foundation

nonisolated final class SpeechAudioBufferRouter {

  init(audioBufferAcceptor: any SpeechAudioBufferAccepting) {
    self.audioBufferAcceptor = audioBufferAcceptor
  }

  func route(_ audioSampleBuffer: CMSampleBuffer, recordingTimestamp: TimeInterval) {
    audioBufferAcceptor.append(
      audioSampleBuffer: audioSampleBuffer,
      recordingTimestamp: recordingTimestamp
    )
  }

  private let audioBufferAcceptor: any SpeechAudioBufferAccepting

}
