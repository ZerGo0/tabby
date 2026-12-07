import XCTest

@testable import Tabby

@MainActor
final class SwitcherModelTests: XCTestCase {
  private func windows(_ count: Int) -> [SwitcherWindow] {
    (0..<count).map { .fixture(windowID: CGWindowID($0 + 1)) }
  }

  private func presented(_ count: Int, backwards: Bool = false) -> SwitcherModel {
    let model = SwitcherModel()
    model.present(windows(count), backwards: backwards)
    return model
  }

  func testPresentSelection() {
    let cases: [(count: Int, backwards: Bool, selected: Int)] = [
      (3, false, 1), (3, true, 2), (1, false, 0),
    ]
    for testCase in cases {
      let model = presented(testCase.count, backwards: testCase.backwards)
      XCTAssertEqual(model.selectedIndex, testCase.selected, "\(testCase)")
    }
  }

  func testMoveWrapsInBothDirections() {
    let model = presented(3)
    model.move(by: 2)
    XCTAssertEqual(model.selectedIndex, 0)
    model.move(by: -1)
    XCTAssertEqual(model.selectedIndex, 2)
  }

  func testReplaceKeepsSelectionInRange() {
    let model = presented(3, backwards: true)
    model.replace(windows(2))
    XCTAssertEqual(model.selectedIndex, 1)
    model.replace([])
    XCTAssertNil(model.selected)
  }

  func testSelectIgnoresInvalidIndex() {
    let model = presented(2)
    model.select(5)
    XCTAssertEqual(model.selectedIndex, 1)
  }
}
