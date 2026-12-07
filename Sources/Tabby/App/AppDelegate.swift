import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
  private static let trustPollInterval: TimeInterval = 1

  private let store = SettingsStore()
  private lazy var settingsWindow = SettingsWindowController(store: store)
  private var tracker: WindowTracker?
  private var controller: SwitcherController?
  private var statusItem: NSStatusItem?
  private var trustTimer: Timer?

  func applicationDidFinishLaunching(_ notification: Notification) {
    NSApp.mainMenu = makeMainMenu()
    let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    statusItem.button?.image = MenuBarIcon.make()
    let menu = NSMenu()
    menu.delegate = self
    statusItem.menu = menu
    self.statusItem = statusItem
    if AccessibilityAccess.isGranted {
      start()
    } else {
      AccessibilityAccess.prompt()
      trustTimer = Timer.scheduledTimer(withTimeInterval: Self.trustPollInterval, repeats: true) {
        [weak self] _ in
        MainActor.assumeIsolated { self?.startWhenTrusted() }
      }
    }
  }

  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
    openSettings()
    return false
  }

  func menuNeedsUpdate(_ menu: NSMenu) {
    menu.removeAllItems()
    if !AccessibilityAccess.isGranted {
      menu.addItem(NSMenuItem(title: "Allow Accessibility access to start Tabby", action: nil, keyEquivalent: ""))
      menu.addItem(item("Open Privacy Settings…", #selector(openAccessibilitySettings)))
      menu.addItem(.separator())
    } else if let error = store.shortcutError {
      menu.addItem(NSMenuItem(title: error, action: nil, keyEquivalent: ""))
      menu.addItem(.separator())
    }
    menu.addItem(item("Settings…", #selector(openSettings), key: ","))
    menu.addItem(.separator())
    menu.addItem(item("Quit Tabby", #selector(quit), key: "q"))
  }

  private func startWhenTrusted() {
    guard AccessibilityAccess.isGranted else { return }
    trustTimer?.invalidate()
    trustTimer = nil
    start()
  }

  private func start() {
    let tracker = WindowTracker(store: store)
    tracker.start()
    let controller = SwitcherController(tracker: tracker, store: store)
    controller.start()
    self.tracker = tracker
    self.controller = controller
    Task {
      await tracker.discoverOffSpaceWindows()
      Trace.log("ready")
    }
  }

  private func makeMainMenu() -> NSMenu {
    let appMenu = NSMenu()
    appMenu.addItem(item("Settings…", #selector(openSettings), key: ","))
    appMenu.addItem(
      NSMenuItem(title: "Close Window", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w"))
    appMenu.addItem(.separator())
    appMenu.addItem(item("Quit Tabby", #selector(quit), key: "q"))
    let appItem = NSMenuItem()
    appItem.submenu = appMenu
    let mainMenu = NSMenu()
    mainMenu.addItem(appItem)
    return mainMenu
  }

  private func item(_ title: String, _ action: Selector, key: String = "") -> NSMenuItem {
    let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
    item.target = self
    return item
  }

  @objc private func openSettings() {
    settingsWindow.show()
  }

  @objc private func openAccessibilitySettings() {
    AccessibilityAccess.openSettings()
  }

  @objc private func quit() {
    NSApp.terminate(nil)
  }
}
