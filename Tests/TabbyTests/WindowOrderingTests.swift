import XCTest

@testable import Tabby

final class WindowOrderingTests: XCTestCase {
  private func window(_ windowID: CGWindowID?, pid: pid_t) -> SwitcherWindow {
    SwitcherWindow(windowID: windowID, pid: pid, appName: "App \(pid)", bundleID: nil, title: "")
  }

  func testRecentWindowsComeFirstInRecencyOrder() {
    let windows = [window(1, pid: 10), window(2, pid: 20), window(3, pid: 30)]
    let ordered = WindowOrdering.ordered(windows, windowRecency: [3, 1, 2], appRecency: [])
    XCTAssertEqual(ordered.map(\.windowID), [3, 1, 2])
  }

  func testUnknownWindowsFollowByAppRecencyThenNewestFirst() {
    let windows = [window(5, pid: 10), window(7, pid: 10), window(6, pid: 20), window(1, pid: 30)]
    let ordered = WindowOrdering.ordered(windows, windowRecency: [1], appRecency: [20, 10])
    XCTAssertEqual(ordered.map(\.windowID), [1, 6, 7, 5])
  }

  func testWindowlessAppsComeLastByAppRecency() {
    let windows = [window(nil, pid: 10), window(nil, pid: 20), window(4, pid: 30)]
    let ordered = WindowOrdering.ordered(windows, windowRecency: [], appRecency: [20])
    XCTAssertEqual(ordered.map(\.id), ["w4", "a20", "a10"])
  }
}
