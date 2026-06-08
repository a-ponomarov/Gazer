
import Foundation

/// Wraps a non-`Sendable` value so it can cross actor boundaries.
/// The caller must guarantee that the wrapped value is not mutated
/// from multiple isolation domains concurrently.
struct UnsafeSendable<Value>: @unchecked Sendable {

  nonisolated(unsafe) let value: Value

  nonisolated init(_ value: Value) {
    self.value = value
  }

}
