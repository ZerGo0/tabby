import Carbon.HIToolbox

extension ShortcutModifier {
  var symbol: String {
    switch self {
    case .control: "⌃"
    case .option: "⌥"
    case .command: "⌘"
    }
  }
}

extension Shortcut {
  private static let maxCharacters = 4
  private static let keyNames: [Int: String] = [
    kVK_Tab: "Tab", kVK_Space: "Space", kVK_Return: "Return", kVK_Escape: "Esc",
    kVK_Delete: "Delete", kVK_ForwardDelete: "Forward Delete", kVK_Home: "Home", kVK_End: "End",
    kVK_PageUp: "Page Up", kVK_PageDown: "Page Down", kVK_LeftArrow: "Left Arrow",
    kVK_RightArrow: "Right Arrow", kVK_UpArrow: "Up Arrow", kVK_DownArrow: "Down Arrow", kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4",
    kVK_F5: "F5", kVK_F6: "F6", kVK_F7: "F7", kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10",
    kVK_F11: "F11", kVK_F12: "F12",
  ]

  var modifierSymbols: String { orderedModifiers.map(\.symbol).joined() }

  var keyName: String {
    Self.keyNames[keyCode] ?? Self.layoutCharacter(for: keyCode)?.uppercased() ?? "Key \(keyCode)"
  }

  var displayName: String { modifierSymbols + keyName }

  private static func layoutCharacter(for keyCode: Int) -> String? {
    guard let source = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue(),
      let layout = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData)
    else { return nil }
    let data = Unmanaged<CFData>.fromOpaque(layout).takeUnretainedValue()
    guard let bytes = CFDataGetBytePtr(data) else { return nil }
    var deadKeyState: UInt32 = 0
    var length = 0
    var characters = [UniChar](repeating: 0, count: maxCharacters)
    let status = UCKeyTranslate(
      UnsafeRawPointer(bytes).assumingMemoryBound(to: UCKeyboardLayout.self), UInt16(keyCode),
      UInt16(kUCKeyActionDisplay), 0, UInt32(LMGetKbdType()),
      OptionBits(kUCKeyTranslateNoDeadKeysBit), &deadKeyState, maxCharacters, &length, &characters)
    guard status == noErr, length > 0 else { return nil }
    let text = String(utf16CodeUnits: characters, count: length)
    return text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : text
  }
}
