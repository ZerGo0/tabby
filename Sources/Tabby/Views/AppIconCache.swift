import AppKit

@MainActor
enum AppIconCache {
  private static var icons: [pid_t: NSImage] = [:]

  static func icon(for pid: pid_t) -> NSImage {
    if let icon = icons[pid] { return icon }
    let icon =
      NSRunningApplication(processIdentifier: pid)?.icon
      ?? NSWorkspace.shared.icon(for: .applicationBundle)
    icons[pid] = icon
    return icon
  }
}
