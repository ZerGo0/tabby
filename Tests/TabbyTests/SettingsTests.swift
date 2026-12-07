import Carbon.HIToolbox
import XCTest

@testable import Tabby

final class SettingsTests: XCTestCase {
  private func withDefaults(_ body: (UserDefaults) throws -> Void) throws {
    let suite = "TabbyTests-\(UUID().uuidString)"
    let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
    defer { defaults.removePersistentDomain(forName: suite) }
    try body(defaults)
  }

  func testDefaults() throws {
    try withDefaults { defaults in
      let settings = Settings(defaults: defaults)
      XCTAssertEqual(settings.shortcut, .switcherDefault)
      XCTAssertEqual(settings.hiddenApps, [])
      XCTAssertEqual(settings.hiddenWhenWindowless, Settings.defaultHiddenWhenWindowless)
    }
  }

  func testShortcutReadsDefaultsAndRejectsUnknownModifiers() throws {
    try withDefaults { defaults in
      defaults.set(["control"], forKey: "shortcutModifiers")
      XCTAssertEqual(
        Settings(defaults: defaults).shortcut, Shortcut(keyCode: kVK_Tab, modifiers: [.control]))
      defaults.set(["control", "hyper"], forKey: "shortcutModifiers")
      XCTAssertEqual(Settings(defaults: defaults).shortcut, .switcherDefault)
    }
  }

  func testSaveRoundTrip() throws {
    try withDefaults { defaults in
      var settings = Settings(defaults: defaults)
      settings.shortcut = Shortcut(keyCode: kVK_ANSI_Grave, modifiers: [.command, .option])
      settings.hiddenApps = ["com.example.one"]
      settings.hiddenWhenWindowless = []
      settings.save(to: defaults)
      XCTAssertEqual(Settings(defaults: defaults), settings)
    }
  }

  func testVisibilityRules() throws {
    try withDefaults { defaults in
      var settings = Settings(defaults: defaults)
      settings.hiddenApps = ["com.example.hidden"]
      XCTAssertFalse(settings.isVisible(.fixture(bundleID: "com.example.hidden")))
      XCTAssertFalse(settings.isVisible(.fixture(windowID: nil, bundleID: "com.apple.finder")))
      XCTAssertTrue(settings.isVisible(.fixture(bundleID: "com.apple.finder")))
      XCTAssertTrue(settings.isVisible(.fixture(windowID: nil)))
    }
  }
}
