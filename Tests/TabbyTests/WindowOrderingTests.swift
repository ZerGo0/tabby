import XCTest

@testable import Tabby

final class WindowOrderingTests: XCTestCase {
  func testOrdering() {
    let cases:
      [(
        name: String, windows: [(CGWindowID?, pid_t)], windowRecency: [CGWindowID],
        appRecency: [pid_t], expected: [String]
      )] = [
        ("recent windows come first", [(1, 10), (2, 20), (3, 30)], [3, 1, 2], [], ["w3", "w1", "w2"]),
        (
          "unknown windows follow by app recency, newest first",
          [(5, 10), (7, 10), (6, 20), (1, 30)], [1], [20, 10], ["w1", "w6", "w7", "w5"]
        ),
        (
          "windowless apps come last by app recency", [(nil, 10), (nil, 20), (4, 30)], [], [20],
          ["w4", "a20", "a10"]
        ),
      ]
    for testCase in cases {
      let windows = testCase.windows.map { SwitcherWindow.fixture(windowID: $0.0, pid: $0.1) }
      let ordered = WindowOrdering.ordered(
        windows, windowRecency: testCase.windowRecency, appRecency: testCase.appRecency)
      XCTAssertEqual(ordered.map(\.id), testCase.expected, testCase.name)
    }
  }
}
