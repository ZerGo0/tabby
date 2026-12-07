import ApplicationServices
import Foundation

struct FoundWindows: @unchecked Sendable {
  let elements: [AXUIElement]
}

enum RemoteWindowSearch {
  private static let tokenLength = 20
  private static let tokenMarker: Int32 = 0x636f_636f
  private static let elementIDRange: Range<UInt64> = 0..<1000
  private static let timeLimit: Duration = .milliseconds(100)

  @concurrent
  nonisolated static func windows(of pid: pid_t) async -> FoundWindows {
    var token = Data(count: tokenLength)
    token.replaceSubrange(0..<4, with: withUnsafeBytes(of: pid) { Data($0) })
    token.replaceSubrange(4..<8, with: withUnsafeBytes(of: Int32(0)) { Data($0) })
    token.replaceSubrange(8..<12, with: withUnsafeBytes(of: tokenMarker) { Data($0) })
    let clock = ContinuousClock()
    let deadline = clock.now + timeLimit
    var elements: [AXUIElement] = []
    for elementID in elementIDRange {
      token.replaceSubrange(12..<20, with: withUnsafeBytes(of: elementID) { Data($0) })
      if let element = _AXUIElementCreateWithRemoteToken(token as CFData)?.takeRetainedValue(),
        let subrole = element.string(kAXSubroleAttribute),
        WindowFilter.subroles.contains(subrole)
      {
        elements.append(element)
      }
      if clock.now > deadline { break }
    }
    return FoundWindows(elements: elements)
  }
}
