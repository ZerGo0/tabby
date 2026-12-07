import AppKit
import SwiftUI

@MainActor
final class SettingsWindowController {
  private static let size = NSSize(width: 520, height: 640)

  private let store: SettingsStore
  private var window: NSWindow?

  init(store: SettingsStore) {
    self.store = store
  }

  func show() {
    let window = window ?? makeWindow()
    self.window = window
    NSApp.activate()
    window.makeKeyAndOrderFront(nil)
  }

  private func makeWindow() -> NSWindow {
    let window = NSWindow(
      contentRect: NSRect(origin: .zero, size: Self.size), styleMask: [.titled, .closable],
      backing: .buffered, defer: false)
    window.title = "Tabby Settings"
    window.contentViewController = NSHostingController(rootView: SettingsView(store: store))
    window.setContentSize(Self.size)
    window.isReleasedWhenClosed = false
    window.center()
    return window
  }
}
