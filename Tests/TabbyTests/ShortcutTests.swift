import AppKit
import Carbon.HIToolbox
import XCTest

@testable import Tabby

final class ShortcutTests: XCTestCase {
  func testRecordedFlags() {
    let cases: [(NSEvent.ModifierFlags, Set<ShortcutModifier>?)] = [
      ([.option], [.option]),
      ([.command, .control], [.command, .control]),
      ([], nil),
      ([.option, .shift], nil),
      ([.capsLock], nil),
    ]
    for (flags, modifiers) in cases {
      XCTAssertEqual(
        Shortcut(keyCode: kVK_Tab, flags: flags)?.modifiers, modifiers, "flags \(flags.rawValue)")
    }
  }

  func testCombinedModifiers() {
    let shortcut = Shortcut(keyCode: kVK_Tab, modifiers: [.command, .control])
    XCTAssertEqual(shortcut.orderedModifiers, [.control, .command])
    XCTAssertEqual(shortcut.modifierFlags, [.command, .control])
    XCTAssertEqual(shortcut.carbonModifiers, UInt32(cmdKey | controlKey))
  }
}
