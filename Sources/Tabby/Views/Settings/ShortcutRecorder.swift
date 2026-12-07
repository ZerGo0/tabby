import AppKit
import Carbon.HIToolbox
import SwiftUI

struct ShortcutRecorder: View {
  private static let minWidth: CGFloat = 110

  @Bindable var store: SettingsStore
  @State private var monitor: Any?
  @State private var hint: String?

  var body: some View {
    VStack(alignment: .trailing, spacing: 4) {
      Button(action: toggle) {
        Text(store.isRecordingShortcut ? "Type shortcut…" : store.settings.shortcut.displayName)
          .frame(minWidth: Self.minWidth)
      }
      .accessibilityLabel(
        store.isRecordingShortcut
          ? "Recording shortcut" : "Shortcut \(store.settings.shortcut.displayName)")
      .accessibilityHint(store.isRecordingShortcut ? "Press Escape to cancel." : "Records a new shortcut.")
      if let hint {
        Text(hint)
          .font(.caption)
          .foregroundStyle(.secondary)
          .multilineTextAlignment(.trailing)
      }
    }
    .onDisappear(perform: stop)
    .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in
      stop()
    }
  }

  private func toggle() {
    if store.isRecordingShortcut {
      stop()
    } else {
      start()
    }
  }

  private func start() {
    hint = "Press a key with ⌃, ⌥, or ⌘. Press Esc to cancel."
    store.isRecordingShortcut = true
    monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
      let keyCode = Int(event.keyCode)
      let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
      MainActor.assumeIsolated { record(keyCode: keyCode, flags: flags) }
      return nil
    }
  }

  private func record(keyCode: Int, flags: NSEvent.ModifierFlags) {
    if keyCode == kVK_Escape, flags.isEmpty {
      stop()
      return
    }
    guard let shortcut = Shortcut(keyCode: keyCode, flags: flags) else {
      hint = "Use ⌃, ⌥, or ⌘ with a key. Shift is for going back."
      return
    }
    store.settings.shortcut = shortcut
    stop()
  }

  private func stop() {
    if let monitor {
      NSEvent.removeMonitor(monitor)
    }
    monitor = nil
    hint = nil
    store.isRecordingShortcut = false
  }
}
