import AppKit
import Carbon.HIToolbox

enum HoldModifier: String, Sendable {
  case option, control, command

  var modifierFlags: NSEvent.ModifierFlags {
    switch self {
    case .option: .option
    case .control: .control
    case .command: .command
    }
  }

  var eventFlags: CGEventFlags {
    switch self {
    case .option: .maskAlternate
    case .control: .maskControl
    case .command: .maskCommand
    }
  }

  var carbonModifiers: UInt32 {
    switch self {
    case .option: UInt32(optionKey)
    case .control: UInt32(controlKey)
    case .command: UInt32(cmdKey)
    }
  }
}

struct Settings: Sendable {
  static let defaultHiddenApps: Set<String> = [
    "com.McAfee.McAfeeSafariHost",
    "com.electron.aqua-voice",
  ]
  static let defaultHiddenWhenWindowless: Set<String> = ["com.apple.finder"]

  var holdModifier: HoldModifier
  var hiddenApps: Set<String>
  var hiddenWhenWindowless: Set<String>

  init(defaults: UserDefaults = .standard) {
    holdModifier =
      defaults.string(forKey: "holdModifier").flatMap(HoldModifier.init(rawValue:)) ?? .option
    hiddenApps = defaults.stringArray(forKey: "hiddenApps").map(Set.init) ?? Self.defaultHiddenApps
    hiddenWhenWindowless =
      defaults.stringArray(forKey: "hiddenWhenWindowless").map(Set.init)
      ?? Self.defaultHiddenWhenWindowless
  }

  func isVisible(_ window: SwitcherWindow) -> Bool {
    guard let bundleID = window.bundleID else { return true }
    if hiddenApps.contains(bundleID) { return false }
    return !(window.isWindowless && hiddenWhenWindowless.contains(bundleID))
  }
}
