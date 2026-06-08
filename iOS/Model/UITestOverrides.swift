
#if DEBUG

import Foundation

struct UITestOverrides {

  let unsupportedDevice: Bool
  let cameraDenied: Bool
  let microphoneDenied: Bool
  let missingVideo: Bool
  let analysisUnavailable: Bool

  static let disabled = UITestOverrides()
  static let fromProcessArguments = UITestOverrides(
    launchArguments: ProcessInfo.processInfo.arguments
  )

  private init() {
    self.unsupportedDevice = false
    self.cameraDenied = false
    self.microphoneDenied = false
    self.missingVideo = false
    self.analysisUnavailable = false
  }

  init(launchArguments: [String]) {
    self.unsupportedDevice = launchArguments.contains("-uiTestUnsupportedDevice")
    self.cameraDenied = launchArguments.contains("-uiTestCameraDenied")
    self.microphoneDenied = launchArguments.contains("-uiTestMicDenied")
    self.missingVideo = launchArguments.contains("-uiTestMissingVideo")
    self.analysisUnavailable = launchArguments.contains("-uiTestAnalysisUnavailable")
  }

  var isActive: Bool {
    unsupportedDevice || cameraDenied || microphoneDenied
      || missingVideo || analysisUnavailable
  }

  var seedsJournal: Bool {
    missingVideo || analysisUnavailable
  }

}

#endif
