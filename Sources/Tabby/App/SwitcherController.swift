import AppKit

@MainActor
final class SwitcherController {
  private static let refreshDelay: Duration = .milliseconds(200)

  private let tracker: WindowTracker
  private let store: SettingsStore
  private let model = SwitcherModel()
  private let hotKeys = HotKeys()
  private lazy var panel = SwitcherPanel(model: model) { [weak self] index in
    self?.model.select(index)
    self?.commit()
  }
  private var isShowing = false
  private var registeredShortcut: Shortcut?

  init(tracker: WindowTracker, store: SettingsStore) {
    self.tracker = tracker
    self.store = store
  }

  func start() {
    hotKeys.onAction = { [weak self] action in self?.handle(action) }
    hotKeys.onFlagsChanged = { [weak self] flags in self?.flagsChanged(flags) }
    hotKeys.onKeyDown = { [weak self] event in self?.keyDown(event) ?? false }
    hotKeys.start()
    updateShortcut()
    store.onChange = { [weak self] in self?.updateShortcut() }
  }

  private var shortcut: Shortcut { store.settings.shortcut }

  private var isHoldDown: Bool {
    CGEventSource.flagsState(.combinedSessionState).contains(shortcut.eventFlags)
  }

  private func updateShortcut() {
    guard !store.isRecordingShortcut else {
      hotKeys.unregister()
      registeredShortcut = nil
      return
    }
    guard registeredShortcut != shortcut else { return }
    do {
      try hotKeys.register(shortcut)
      registeredShortcut = shortcut
      store.shortcutError = nil
    } catch {
      registeredShortcut = nil
      store.shortcutError = "Another app uses this shortcut. Choose a different one."
      Trace.log("error", ["message": error.localizedDescription])
    }
  }

  private var mouseScreen: NSScreen? {
    let mouse = NSEvent.mouseLocation
    return NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
  }

  private func handle(_ action: HotKeys.Action) {
    let command: SwitcherCommand = action == .next ? .next : .previous
    guard isShowing else {
      show(backwards: command == .previous)
      return
    }
    run(command)
  }

  private func show(backwards: Bool) {
    let windows = tracker.snapshot()
    guard !windows.isEmpty else { return }
    model.present(windows, backwards: backwards)
    guard isHoldDown else {
      focusSelected()
      return
    }
    isShowing = true
    present()
  }

  private func present() {
    guard let screen = mouseScreen else { return }
    panel.present(model.items, on: screen)
    let primaryTop = NSScreen.screens.first?.frame.maxY ?? 0
    let frame = panel.frame
    Trace.log(
      "shown",
      [
        "items": model.items.map(Trace.fields),
        "selected": model.selectedIndex,
        "frame": [frame.minX, primaryTop - frame.maxY, frame.width, frame.height],
      ])
  }

  private func flagsChanged(_ flags: NSEvent.ModifierFlags) {
    guard isShowing, !flags.contains(shortcut.modifierFlags) else { return }
    commit()
  }

  private func keyDown(_ event: NSEvent) -> Bool {
    guard isShowing else { return false }
    if let command = SwitcherCommand(
      keyCode: Int(event.keyCode), shift: event.modifierFlags.contains(.shift))
    {
      run(command)
    }
    return true
  }

  private func run(_ command: SwitcherCommand) {
    switch command {
    case .next: model.move(by: 1)
    case .previous: model.move(by: -1)
    case .focus: commit()
    case .cancel: cancel()
    case .close: act { WindowActions.close(self.tracker.element(for: $0)) }
    case .minimize: act { WindowActions.toggleMinimized(self.tracker.element(for: $0)) }
    case .quit: act(WindowActions.quit)
    case .hide: act(WindowActions.toggleHidden)
    }
    Trace.log("command", ["command": "\(command)", "selected": model.selectedIndex])
  }

  private func act(_ action: @escaping (SwitcherWindow) -> Void) {
    guard let window = model.selected else { return }
    action(window)
    Task {
      try? await Task.sleep(for: Self.refreshDelay)
      guard isShowing else { return }
      let windows = tracker.snapshot()
      guard !windows.isEmpty else {
        cancel()
        return
      }
      model.replace(windows)
      present()
    }
  }

  private func commit() {
    guard isShowing else { return }
    hide()
    focusSelected()
  }

  private func cancel() {
    guard isShowing else { return }
    hide()
    Trace.log("cancel")
  }

  private func hide() {
    isShowing = false
    panel.orderOut(nil)
  }

  private func focusSelected() {
    guard let window = model.selected else { return }
    tracker.noteFocused(window)
    WindowActions.focus(window, element: tracker.element(for: window))
    Trace.log("focus", Trace.fields(window))
  }
}
