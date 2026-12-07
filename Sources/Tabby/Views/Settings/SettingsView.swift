import SwiftUI

struct SettingsView: View {
  private static let statusRefreshInterval: Duration = .seconds(1)

  @Bindable var store: SettingsStore
  @State private var launchAtLogin = LaunchAtLogin.isEnabled
  @State private var needsLoginApproval = LaunchAtLogin.needsApproval
  @State private var launchAtLoginError: String?
  @State private var isAccessibilityGranted = AccessibilityAccess.isGranted

  var body: some View {
    Form {
      Section {
        LabeledContent("Shortcut") {
          ShortcutRecorder(store: store)
        }
        if let error = store.shortcutError {
          Label(error, systemImage: "exclamationmark.triangle.fill")
            .foregroundStyle(.orange)
        }
        Toggle("Launch at login", isOn: launchAtLoginBinding)
        if needsLoginApproval {
          LabeledContent("Allow Tabby in Login Items to finish.") {
            Button("Open Login Items") { LaunchAtLogin.openLoginItemsSettings() }
          }
        }
        if let launchAtLoginError {
          Label(launchAtLoginError, systemImage: "exclamationmark.triangle.fill")
            .foregroundStyle(.orange)
        }
      } header: {
        Text("General")
      } footer: {
        Text(
          "Hold \(store.settings.shortcut.modifierSymbols) and press \(store.settings.shortcut.keyName) to switch windows. Add Shift to go back."
        )
      }

      HiddenAppsSection(
        title: "Always hidden",
        footer: "Tabby never shows the windows of these apps.",
        bundleIDs: $store.settings.hiddenApps)

      HiddenAppsSection(
        title: "Hidden without windows",
        footer: "Tabby shows these apps only when they have an open window.",
        bundleIDs: $store.settings.hiddenWhenWindowless)

      Section {
        LabeledContent("Accessibility") {
          if isAccessibilityGranted {
            Label("Allowed", systemImage: "checkmark.circle.fill")
              .foregroundStyle(.green)
          } else {
            HStack {
              Label("Not allowed", systemImage: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
              Button("Open Privacy Settings") { AccessibilityAccess.openSettings() }
            }
          }
        }
      } header: {
        Text("Permissions")
      } footer: {
        Text("Tabby needs Accessibility access to list and focus windows.")
      }
    }
    .formStyle(.grouped)
    .task {
      while !Task.isCancelled {
        refreshStatus()
        try? await Task.sleep(for: Self.statusRefreshInterval)
      }
    }
  }

  private var launchAtLoginBinding: Binding<Bool> {
    Binding(
      get: { launchAtLogin },
      set: { enabled in
        do {
          try LaunchAtLogin.setEnabled(enabled)
          launchAtLoginError = nil
        } catch {
          launchAtLoginError =
            "Tabby could not change this setting. Install Tabby in the Applications folder, then try again."
          Trace.log("error", ["message": error.localizedDescription])
        }
        refreshStatus()
      })
  }

  private func refreshStatus() {
    launchAtLogin = LaunchAtLogin.isEnabled
    needsLoginApproval = LaunchAtLogin.needsApproval
    isAccessibilityGranted = AccessibilityAccess.isGranted
  }
}
