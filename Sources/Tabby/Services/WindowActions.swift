import AppKit
import ApplicationServices

@MainActor
enum WindowActions {
  static func focus(_ window: SwitcherWindow, element: AXUIElement?) {
    guard let app = NSRunningApplication(processIdentifier: window.pid) else { return }
    if app.isHidden { app.unhide() }
    guard let windowID = window.windowID, let element else {
      if let url = app.bundleURL {
        NSWorkspace.shared.openApplication(at: url, configuration: .init())
      } else {
        app.activate()
      }
      return
    }
    if window.isMinimized { element.set(kAXMinimizedAttribute, kCFBooleanFalse) }
    if !SkyLight.focus(pid: window.pid, windowID: windowID) { app.activate() }
    element.perform(kAXRaiseAction)
  }

  static func close(_ element: AXUIElement?) {
    element?.element(kAXCloseButtonAttribute)?.perform(kAXPressAction)
  }

  static func toggleMinimized(_ element: AXUIElement?) {
    guard let element else { return }
    let isMinimized = element.bool(kAXMinimizedAttribute) ?? false
    element.set(kAXMinimizedAttribute, (!isMinimized) as CFBoolean)
  }

  static func quit(_ window: SwitcherWindow) {
    NSRunningApplication(processIdentifier: window.pid)?.terminate()
  }

  static func toggleHidden(_ window: SwitcherWindow) {
    guard let app = NSRunningApplication(processIdentifier: window.pid) else { return }
    if app.isHidden { app.unhide() } else { app.hide() }
  }
}
