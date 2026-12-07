import CoreGraphics

struct SwitcherWindow: Equatable, Codable, Sendable, Identifiable {
  var windowID: CGWindowID?
  var pid: pid_t
  var appName: String
  var bundleID: String?
  var title: String
  var isMinimized = false
  var isHidden = false
  var isFullscreen = false

  var id: String { windowID.map { "w\($0)" } ?? "a\(pid)" }
  var isWindowless: Bool { windowID == nil }
  var displayTitle: String {
    isWindowless || title.isEmpty ? appName : "\(appName) - \(title)"
  }
}
