import CoreGraphics

@testable import Tabby

extension SwitcherWindow {
  static func fixture(
    windowID: CGWindowID? = 1, pid: pid_t = 1, bundleID: String? = nil, title: String = ""
  ) -> SwitcherWindow {
    SwitcherWindow(
      windowID: windowID, pid: pid, appName: "App \(pid)", bundleID: bundleID, title: title)
  }
}
