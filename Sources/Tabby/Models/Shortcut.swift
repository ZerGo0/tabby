import AppKit
import Carbon.HIToolbox

enum ShortcutModifier: String, CaseIterable, Sendable {
  case control, option, command

  var modifierFlags: NSEvent.ModifierFlags {
    switch self {
    case .control: .control
    case .option: .option
    case .command: .command
    }
  }

  var eventFlags: CGEventFlags {
    switch self {
    case .control: .maskControl
    case .option: .maskAlternate
    case .command: .maskCommand
    }
  }

  var carbonModifiers: UInt32 {
    switch self {
    case .control: UInt32(controlKey)
    case .option: UInt32(optionKey)
    case .command: UInt32(cmdKey)
    }
  }
}

struct Shortcut: Equatable, Sendable {
  static let switcherDefault = Shortcut(keyCode: kVK_Tab, modifiers: [.option])

  let keyCode: Int
  let modifiers: Set<ShortcutModifier>

  init(keyCode: Int, modifiers: Set<ShortcutModifier>) {
    self.keyCode = keyCode
    self.modifiers = modifiers
  }

  init?(keyCode: Int, flags: NSEvent.ModifierFlags) {
    guard !flags.contains(.shift) else { return nil }
    let modifiers = Set(ShortcutModifier.allCases.filter { flags.contains($0.modifierFlags) })
    guard !modifiers.isEmpty else { return nil }
    self.init(keyCode: keyCode, modifiers: modifiers)
  }

  var orderedModifiers: [ShortcutModifier] { ShortcutModifier.allCases.filter(modifiers.contains) }
  var modifierFlags: NSEvent.ModifierFlags { NSEvent.ModifierFlags(modifiers.map(\.modifierFlags)) }
  var eventFlags: CGEventFlags { CGEventFlags(modifiers.map(\.eventFlags)) }
  var carbonModifiers: UInt32 { modifiers.reduce(0) { $0 | $1.carbonModifiers } }
}
