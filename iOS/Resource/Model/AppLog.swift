
import OSLog

enum AppLog {

  nonisolated static let recording = Logger(subsystem: "Gazer", category: "recording")
  nonisolated static let arSession = Logger(subsystem: "Gazer", category: "arSession")
  nonisolated static let audioSession = Logger(subsystem: "Gazer", category: "audioSession")
  nonisolated static let speech = Logger(subsystem: "Gazer", category: "speech")
  nonisolated static let foundationModels = Logger(subsystem: "Gazer", category: "foundationModels")
  nonisolated static let persistence = Logger(subsystem: "Gazer", category: "persistence")

}
