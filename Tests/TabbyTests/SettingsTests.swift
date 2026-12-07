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
    XCTAssertFalse(settings.isVisible(.fixture(bundleID: "com.electron.aqua-voice")))
    XCTAssertFalse(settings.isVisible(.fixture(windowID: nil, bundleID: "com.apple.finder")))
    XCTAssertTrue(settings.isVisible(.fixture(bundleID: "com.apple.finder")))
    XCTAssertTrue(settings.isVisible(.fixture(windowID: nil)))
  }
}
