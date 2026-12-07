import AppKit
import ApplicationServices

@MainActor
final class WindowTracker {
  private final class TrackedApp {
    let app: NSRunningApplication
    let element: AXUIElement
    var observer: AXObserver?
    var windows: [CGWindowID: AXUIElement] = [:]

    init(app: NSRunningApplication) {
      self.app = app
      element = AXUIElementCreateApplication(app.processIdentifier)
    }
  }

  private static let messagingTimeout: Float = 0.25
  private static let observedNotifications = [
    kAXWindowCreatedNotification, kAXFocusedWindowChangedNotification,
  ]

  private let store: SettingsStore
  private var apps: [pid_t: TrackedApp] = [:]
  private var windowRecency: [CGWindowID] = []
  private var appRecency: [pid_t] = []
  private var workspaceObservers: [NSObjectProtocol] = []

  init(store: SettingsStore) {
    self.store = store
  }

  func start() {
    AXUIElementSetMessagingTimeout(AXUIElementCreateSystemWide(), Self.messagingTimeout)
    windowRecency = WindowServer.onScreenWindowIDs()
    syncRunningApps()
    if let frontmost = NSWorkspace.shared.frontmostApplication { appActivated(frontmost) }
    observeWorkspace()
  }

  func discoverOffSpaceWindows() async {
    for tracked in apps.values { mergeVisibleWindows(of: tracked) }
    let known = Set(apps.values.flatMap { $0.windows.keys })
    let candidates = WindowServer.windowIDsByPID().filter { pid, windowIDs in
      apps[pid] != nil && !windowIDs.isSubset(of: known)
    }
    for pid in candidates.keys {
      let found = await RemoteWindowSearch.windows(of: pid)
      for element in found.elements { adopt(element, pid: pid) }
    }
  }

  func snapshot() -> [SwitcherWindow] {
    syncRunningApps()
    let settings = store.settings
    var items: [SwitcherWindow] = []
    for tracked in apps.values {
      let app = tracked.app
      if let bundleID = app.bundleIdentifier, settings.hiddenApps.contains(bundleID) { continue }
      mergeVisibleWindows(of: tracked)
      let appName = app.localizedName ?? app.bundleIdentifier ?? "\(app.processIdentifier)"
      let base = SwitcherWindow(
        pid: app.processIdentifier, appName: appName, bundleID: app.bundleIdentifier, title: "",
        isHidden: app.isHidden)
      var switchable: [(windowID: CGWindowID, attributes: WindowAttributes)] = []
      for (windowID, element) in tracked.windows {
        switch WindowAttributes.read(element) {
        case .destroyed:
          tracked.windows[windowID] = nil
        case .unavailable:
          continue
        case .valid(let attributes):
          if WindowFilter.isSwitchable(subrole: attributes.subrole, size: attributes.size) {
            switchable.append((windowID, attributes))
          }
        }
      }
      let inactiveTabs =
        switchable.count > 1
        ? TabFilter.inactiveTabIndices(
          titles: switchable.map(\.attributes.title),
          tabGroups: switchable.map(\.attributes.tabTitles))
        : []
      let appWindows = switchable.enumerated().compactMap { index, entry -> SwitcherWindow? in
        guard !inactiveTabs.contains(index) else { return nil }
        var window = base
        window.windowID = entry.windowID
        window.title = entry.attributes.title
        window.isMinimized = entry.attributes.isMinimized
        window.isFullscreen = entry.attributes.isFullscreen
        return window
      }
      items += appWindows.isEmpty ? [base] : appWindows
    }
    return WindowOrdering.ordered(
      items.filter(settings.isVisible), windowRecency: windowRecency, appRecency: appRecency)
  }

  func element(for window: SwitcherWindow) -> AXUIElement? {
    window.windowID.flatMap { apps[window.pid]?.windows[$0] }
  }

  func noteFocused(_ window: SwitcherWindow) {
    bumpApp(window.pid)
    if let windowID = window.windowID { bumpWindow(windowID) }
  }

  private func syncRunningApps() {
    let running = NSWorkspace.shared.runningApplications
    let runningPIDs = Set(running.map(\.processIdentifier))
    for pid in apps.keys where !runningPIDs.contains(pid) { forget(pid) }
    for app in running { track(app) }
  }

  private func track(_ app: NSRunningApplication) {
    let pid = app.processIdentifier
    guard app.activationPolicy == .regular, apps[pid] == nil, pid != getpid() else { return }
    let tracked = TrackedApp(app: app)
    apps[pid] = tracked
    var observer: AXObserver?
    guard AXObserverCreate(pid, Self.observerCallback, &observer) == .success, let observer else {
      return
    }
    let refcon = Unmanaged.passUnretained(self).toOpaque()
    for notification in Self.observedNotifications {
      AXObserverAddNotification(observer, tracked.element, notification as CFString, refcon)
    }
    CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .defaultMode)
    tracked.observer = observer
  }

  private func forget(_ pid: pid_t) {
    guard let tracked = apps.removeValue(forKey: pid) else { return }
    if let observer = tracked.observer {
      CFRunLoopRemoveSource(
        CFRunLoopGetMain(), AXObserverGetRunLoopSource(observer), .defaultMode)
    }
    let windowIDs = Set(tracked.windows.keys)
    windowRecency.removeAll { windowIDs.contains($0) }
    appRecency.removeAll { $0 == pid }
  }

  private func mergeVisibleWindows(of tracked: TrackedApp) {
    for element in tracked.element.elements(kAXWindowsAttribute) {
      guard let windowID = element.windowID, tracked.windows[windowID] == nil else { continue }
      tracked.windows[windowID] = element
    }
  }

  private func adopt(_ element: AXUIElement, pid: pid_t) {
    guard let tracked = apps[pid], let windowID = element.windowID else { return }
    tracked.windows[windowID] = element
  }

  private func bumpWindow(_ windowID: CGWindowID) {
    windowRecency.removeAll { $0 == windowID }
    windowRecency.insert(windowID, at: 0)
  }

  private func bumpApp(_ pid: pid_t) {
    appRecency.removeAll { $0 == pid }
    appRecency.insert(pid, at: 0)
  }

  private func appActivated(_ app: NSRunningApplication) {
    track(app)
    let pid = app.processIdentifier
    bumpApp(pid)
    guard let tracked = apps[pid], let window = tracked.element.element(kAXFocusedWindowAttribute)
    else { return }
    adopt(window, pid: pid)
    if let windowID = window.windowID { bumpWindow(windowID) }
  }

  private func handle(_ notification: String, element: AXUIElement) {
    var pid: pid_t = 0
    guard AXUIElementGetPid(element, &pid) == .success, let windowID = element.windowID else {
      return
    }
    adopt(element, pid: pid)
    if notification == kAXFocusedWindowChangedNotification,
      NSWorkspace.shared.frontmostApplication?.processIdentifier == pid
    {
      bumpWindow(windowID)
    }
  }

  private func observeWorkspace() {
    let center = NSWorkspace.shared.notificationCenter
    let handlers:
      [(Notification.Name, @MainActor @Sendable (WindowTracker, NSRunningApplication) -> Void)] = [
      (NSWorkspace.didActivateApplicationNotification, { $0.appActivated($1) }),
      (NSWorkspace.didLaunchApplicationNotification, { $0.track($1) }),
      (NSWorkspace.didTerminateApplicationNotification, { $0.forget($1.processIdentifier) }),
    ]
    workspaceObservers = handlers.map { name, handler in
      center.addObserver(forName: name, object: nil, queue: .main) { [weak self] notification in
        guard
          let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey]
            as? NSRunningApplication
        else { return }
        MainActor.assumeIsolated {
          guard let self else { return }
          handler(self, app)
        }
      }
    }
  }

  private static let observerCallback: AXObserverCallback = { _, element, notification, refcon in
    guard let refcon else { return }
    let tracker = Unmanaged<WindowTracker>.fromOpaque(refcon).takeUnretainedValue()
    let name = notification as String
    nonisolated(unsafe) let window = element
    MainActor.assumeIsolated { tracker.handle(name, element: window) }
  }
}
