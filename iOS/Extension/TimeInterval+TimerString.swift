
import Foundation

extension TimeInterval {

  var timerString: String {
    let minutes = Int(self) / 60
    let seconds = Int(self) % 60
    return String(format: "%d:%02d", minutes, seconds)
  }

}
