import XCTest

@testable import Tabby

final class SettingsTests: XCTestCase {
  private func makeDefaults() throws -> (UserDefaults, String) {
    let suite = "TabbyTests-\(UUID().uuidString)"
    return (try XCTUnwrap(UserDefaults(suiteName: suite)), suite)
  }

  func testDefaultsMatchAltTabSetup() throws {
    let (defaults, suite) = try makeDefaults()
    defer { defaults.removePersistentDomain(forName: suite) }
    let settings = Settings(defaults: defaults)
    XCTAssertEqual(settings.holdModifier, .option)
    XCTAssertEqual(settings.hiddenApps, Settings.defaultHiddenApps)
    XCTAssertEqual(settings.hiddenWhenWindowless, Settings.defaultHiddenWhenWindowless)
  }

  func testHoldModifierReadsDefaultsAndRejectsUnknownValues() throws {
    let (defaults, suite) = try makeDefaults()
    defer { defaults.removePersistentDomain(forName: suite) }
    defaults.set("control", forKey: "holdModifier")
    XCTAssertEqual(Settings(defaults: defaults).holdModifier, .control)
    defaults.set("hyper", forKey: "holdModifier")
    XCTAssertEqual(Settings(defaults: defaults).holdModifier, .option)
  }

  func testVisibilityRules() throws {
    let (defaults, suite) = try makeDefaults()
    defer { defaults.removePersistentDomain(forName: suite) }
    let settings = Settings(defaults: defaults)
    func window(_ bundleID: String?, windowID: CGWindowID?) -> SwitcherWindow {
      SwitcherWindow(windowID: windowID, pid: 1, appName: "App", bundleID: bundleID, title: "")
    }
    XCTAssertFalse(settings.isVisible(window("com.electron.aqua-voice", windowID: 1)))
    XCTAssertFalse(settings.isVisible(window("com.apple.finder", windowID: nil)))
    XCTAssertTrue(settings.isVisible(window("com.apple.finder", windowID: 1)))
    XCTAssertTrue(settings.isVisible(window(nil, windowID: nil)))
  }
}
