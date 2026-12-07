import Foundation

enum Trace {
  static let isEnabled = UserDefaults.standard.bool(forKey: "trace")

  static func log(_ event: String, _ fields: [String: Any] = [:]) {
    guard isEnabled else { return }
    var payload = fields
    payload["event"] = event
    guard let data = try? JSONSerialization.data(withJSONObject: payload, options: [.sortedKeys])
    else { return }
    FileHandle.standardError.write(data + Data("\n".utf8))
  }

  static func fields(_ window: SwitcherWindow) -> [String: Any] {
    var fields: [String: Any] = ["pid": window.pid, "title": window.displayTitle]
    if let windowID = window.windowID { fields["windowID"] = windowID }
    return fields
  }
}
