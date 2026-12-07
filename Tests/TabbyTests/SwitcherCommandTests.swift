import Carbon.HIToolbox
import XCTest

@testable import Tabby

final class SwitcherCommandTests: XCTestCase {
  func testKeyMapping() {
    XCTAssertEqual(SwitcherCommand(keyCode: kVK_Tab, shift: false), .next)
    XCTAssertEqual(SwitcherCommand(keyCode: kVK_Tab, shift: true), .previous)
    XCTAssertEqual(SwitcherCommand(keyCode: kVK_UpArrow, shift: false), .previous)
    XCTAssertEqual(SwitcherCommand(keyCode: kVK_DownArrow, shift: false), .next)
    XCTAssertEqual(SwitcherCommand(keyCode: kVK_Return, shift: false), .focus)
    XCTAssertEqual(SwitcherCommand(keyCode: kVK_Escape, shift: false), .cancel)
    XCTAssertEqual(SwitcherCommand(keyCode: kVK_ANSI_W, shift: false), .close)
    XCTAssertEqual(SwitcherCommand(keyCode: kVK_ANSI_M, shift: false), .minimize)
    XCTAssertEqual(SwitcherCommand(keyCode: kVK_ANSI_Q, shift: false), .quit)
    XCTAssertEqual(SwitcherCommand(keyCode: kVK_ANSI_H, shift: false), .hide)
    XCTAssertNil(SwitcherCommand(keyCode: kVK_ANSI_A, shift: false))
  }
}
