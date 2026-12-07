import AppKit
import ServiceManagement

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
  private static let trustPollInterval: TimeInterval = 1
  private static let accessibilitySettingsURL = URL(
    string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!

  private let settings = Settings()
  private var tracker: WindowTracker?
  private var controller: SwitcherController?
  private var statusItem: NSStatusItem?
  private var trustTimer: Timer?
  private var problem: String?

  func applicationDidFinishLaunching(_ notification: Notification) {
    statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    statusItem?.button?.image = NSImage(
      systemSymbolName: "rectangle.stack", accessibilityDescription: "Tabby")
    if AXIsProcessTrusted() {
      start()
    } else {
      problem = "Allow Accessibility access to start Tabby"
      AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
      trustTimer = Timer.scheduledTimer(withTimeInterval: Self.trustPollInterval, repeats: true) {
        [weak self] _ in
        MainActor.assumeIsolated { self?.startWhenTrusted() }
      }
    }
    rebuildMenu()
  }

  private func startWhenTrusted() {
    guard AXIsProcessTrusted() else { return }
    trustTimer?.invalidate()
    trustTimer = nil
    problem = nil
    start()
    rebuildMenu()
  }

  private func start() {
    let tracker = WindowTracker(settings: settings)
    tracker.start()
    let controller = SwitcherController(tracker: tracker, settings: settings)
    do {
      try controller.start()
    } catch {
      problem = error.localizedDescription
      Trace.log("error", ["message": error.localizedDescription])
    }
    self.tracker = tracker
    self.controller = controller
    Task {
      await tracker.discoverOffSpaceWindows()
      Trace.log("ready")
    }
  }

  private func rebuildMenu() {
    let menu = NSMenu()
    if let problem {
      menu.addItem(NSMenuItem(title: problem, action: nil, keyEquivalent: ""))
      menu.addItem(item("Open Accessibility Settings…", #selector(openAccessibilitySettings)))
      menu.addItem(.separator())
    }
    let launchAtLogin = item("Launch at Login", #selector(toggleLaunchAtLogin))
    launchAtLogin.state = SMAppService.mainApp.status == .enabled ? .on : .off
    menu.addItem(launchAtLogin)
    menu.addItem(.separator())
    menu.addItem(item("Quit Tabby", #selector(quit), key: "q"))
    statusItem?.menu = menu
  }

  private func item(_ title: String, _ action: Selector, key: String = "") -> NSMenuItem {
    let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
    item.target = self
    return item
  }

  @objc private func toggleLaunchAtLogin() {
    do {
      if SMAppService.mainApp.status == .enabled {
        try SMAppService.mainApp.unregister()
      } else {
        try SMAppService.mainApp.register()
      }
    } catch {
      NSAlert(error: error).runModal()
    }
    rebuildMenu()
  }

  @objc private func openAccessibilitySettings() {
    NSWorkspace.shared.open(Self.accessibilitySettingsURL)
  }

  @objc private func quit() {
    NSApp.terminate(nil)
  }
}
