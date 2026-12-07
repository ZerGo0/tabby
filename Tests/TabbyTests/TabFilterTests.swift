import XCTest

@testable import Tabby

final class TabFilterTests: XCTestCase {
  func testHidesInactiveTabsOfATabGroup() {
    let titles = ["build", "editor", "logs", "other window"]
    let tabGroups: [[String]?] = [nil, ["build", "editor", "logs"], nil, nil]
    XCTAssertEqual(
      TabFilter.inactiveTabIndices(titles: titles, tabGroups: tabGroups), [0, 2])
  }

  func testDuplicateTitlesHideOnlyOneWindowPerTab() {
    let titles = ["shell", "shell", "shell"]
    let tabGroups: [[String]?] = [["shell", "shell"], nil, nil]
    XCTAssertEqual(TabFilter.inactiveTabIndices(titles: titles, tabGroups: tabGroups), [1])
  }

  func testWindowsWithoutTabGroupsStayVisible() {
    let titles = ["a", "b"]
    XCTAssertEqual(TabFilter.inactiveTabIndices(titles: titles, tabGroups: [nil, nil]), [])
    XCTAssertEqual(TabFilter.inactiveTabIndices(titles: titles, tabGroups: [["a"], nil]), [])
  }
}
