import ApplicationServices
import XCTest

@testable import Tabby

final class WindowFilterTests: XCTestCase {
  func testAcceptsStandardWindowsAndDialogs() {
    let size = CGSize(width: 800, height: 600)
    XCTAssertTrue(WindowFilter.isSwitchable(subrole: kAXStandardWindowSubrole, size: size))
    XCTAssertTrue(WindowFilter.isSwitchable(subrole: kAXDialogSubrole, size: size))
  }

  func testRejectsOtherSubrolesTinyAndUnknownSizes() {
    XCTAssertFalse(
      WindowFilter.isSwitchable(
        subrole: kAXFloatingWindowSubrole, size: CGSize(width: 800, height: 600)))
    XCTAssertFalse(
      WindowFilter.isSwitchable(
        subrole: kAXStandardWindowSubrole, size: CGSize(width: 90, height: 600)))
    XCTAssertFalse(WindowFilter.isSwitchable(subrole: kAXStandardWindowSubrole, size: nil))
    XCTAssertFalse(WindowFilter.isSwitchable(subrole: nil, size: CGSize(width: 800, height: 600)))
  }
}
