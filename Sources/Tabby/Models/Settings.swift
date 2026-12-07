import Foundation

struct Settings: Equatable, Sendable {
  private enum Key {
    static let shortcutKeyCode = "shortcutKeyCode"
    static let shortcutModifiers = "shortcutModifiers"
    static let hiddenApps = "hiddenApps"
    static let hiddenWhenWindowless = "hiddenWhenWindowless"
  }

  static let defaultHiddenWhenWindowless: Set<String> = ["com.apple.finder"]

  var shortcut: Shortcut
  var hiddenApps: Set<String>
  var hiddenWhenWindowless: Set<String>

  init(defaults: UserDefaults = .standard) {
    shortcut = Self.shortcut(from: defaults) ?? .switcherDefault
    hiddenApps = defaults.stringArray(forKey: Key.hiddenApps).map(Set.init) ?? []
    hiddenWhenWindowless =
      defaults.stringArray(forKey: Key.hiddenWhenWindowless).map(Set.init)
      ?? Self.defaultHiddenWhenWindowless
  }

  func save(to defaults: UserDefaults) {
    defaults.set(shortcut.keyCode, forKey: Key.shortcutKeyCode)
    defaults.set(shortcut.orderedModifiers.map(\.rawValue), forKey: Key.shortcutModifiers)
    defaults.set(hiddenApps.sorted(), forKey: Key.hiddenApps)
    defaults.set(hiddenWhenWindowless.sorted(), forKey: Key.hiddenWhenWindowless)
  }

  private static func shortcut(from defaults: UserDefaults) -> Shortcut? {
    guard let names = defaults.stringArray(forKey: Key.shortcutModifiers) else { return nil }
    let modifiers = names.compactMap(ShortcutModifier.init(rawValue:))
    guard !modifiers.isEmpty, modifiers.count == names.count else { return nil }
    let keyCode =
      defaults.object(forKey: Key.shortcutKeyCode) as? Int ?? Shortcut.switcherDefault.keyCode
    return Shortcut(keyCode: keyCode, modifiers: Set(modifiers))
  }

  func isVisible(_ window: SwitcherWindow) -> Bool {
    guard let bundleID = window.bundleID else { return true }
    if hiddenApps.contains(bundleID) { return false }
    return !(window.isWindowless && hiddenWhenWindowless.contains(bundleID))
  }
}
