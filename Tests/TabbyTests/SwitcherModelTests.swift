import XCTest

@testable import Tabby

@MainActor
final class SwitcherModelTests: XCTestCase {
  private func windows(_ count: Int) -> [SwitcherWindow] {
    (0..<count).map {
      SwitcherWindow(
        windowID: CGWindowID($0 + 1), pid: 1, appName: "App", bundleID: nil, title: "\($0)")
    }
  }

  func testPresentSelectsSecondWindow() {
    let model = SwitcherModel()
    model.present(windows(3), backwards: false)
    XCTAssertEqual(model.selectedIndex, 1)
  }

  func testPresentBackwardsSelectsLastWindow() {
    let model = SwitcherModel()
    model.present(windows(3), backwards: true)
    XCTAssertEqual(model.selectedIndex, 2)
  }

  func testPresentWithOneWindowSelectsIt() {
    let model = SwitcherModel()
    model.present(windows(1), backwards: false)
    XCTAssertEqual(model.selectedIndex, 0)
  }

  func testMoveWrapsInBothDirections() {
    let model = SwitcherModel()
    model.present(windows(3), backwards: false)
    model.move(by: 2)
    XCTAssertEqual(model.selectedIndex, 0)
    model.move(by: -1)
    XCTAssertEqual(model.selectedIndex, 2)
  }

  func testReplaceKeepsSelectionInRange() {
    let model = SwitcherModel()
    model.present(windows(3), backwards: true)
    model.replace(windows(2))
    XCTAssertEqual(model.selectedIndex, 1)
    model.replace([])
    XCTAssertNil(model.selected)
  }

  func testSelectIgnoresInvalidIndex() {
    let model = SwitcherModel()
    model.present(windows(2), backwards: false)
    model.select(5)
    XCTAssertEqual(model.selectedIndex, 1)
  }
}
