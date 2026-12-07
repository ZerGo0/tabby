import AppKit
import ApplicationServices

@MainActor
enum AccessibilityAccess {
  private static let settingsURL = URL(
    string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!

  static var isGranted: Bool { AXIsProcessTrusted() }

  static func prompt() {
    AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
  }

  static func openSettings() {
    NSWorkspace.shared.open(settingsURL)
  }
}
