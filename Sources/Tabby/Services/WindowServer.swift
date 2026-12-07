import CoreGraphics
import Foundation

enum WindowServer {
  private static let normalLayer = 0

  static func onScreenWindowIDs() -> [CGWindowID] {
    windows([.optionOnScreenOnly, .excludeDesktopElements]).map(\.windowID)
  }

  static func windowIDsByPID() -> [pid_t: Set<CGWindowID>] {
    windows([.optionAll, .excludeDesktopElements])
      .filter { WindowFilter.isLargeEnough($0.size) }
      .reduce(into: [:]) { $0[$1.pid, default: []].insert($1.windowID) }
  }

  private static func windows(_ options: CGWindowListOption) -> [(
    windowID: CGWindowID, pid: pid_t, size: CGSize
  )] {
    guard let list = CGWindowListCopyWindowInfo(options, kCGNullWindowID) as? [[String: Any]] else {
      return []
    }
    return list.compactMap { info in
      guard info[kCGWindowLayer as String] as? Int == normalLayer,
        let windowID = info[kCGWindowNumber as String] as? CGWindowID,
        let pid = info[kCGWindowOwnerPID as String] as? pid_t,
        let boundsInfo = info[kCGWindowBounds as String] as? NSDictionary,
        let bounds = CGRect(dictionaryRepresentation: boundsInfo)
      else { return nil }
      return (windowID, pid, bounds.size)
    }
  }
}
