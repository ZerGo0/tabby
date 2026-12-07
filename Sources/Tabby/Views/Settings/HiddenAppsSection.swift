import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct HiddenAppsSection: View {
  private static let iconSize: CGFloat = 20
  private static let applicationsFolder = URL(fileURLWithPath: "/Applications")

  let title: String
  let footer: String
  @Binding var bundleIDs: Set<String>
  @State private var notice: String?

  var body: some View {
    Section {
      if bundleIDs.isEmpty {
        Text("No apps").foregroundStyle(.secondary)
      }
      ForEach(apps) { app in
        HStack(spacing: 10) {
          Image(nsImage: app.icon)
            .resizable()
            .frame(width: Self.iconSize, height: Self.iconSize)
            .accessibilityHidden(true)
          VStack(alignment: .leading, spacing: 1) {
            Text(app.name)
            Text(app.isInstalled ? app.bundleID : "Not installed")
              .font(.caption)
              .foregroundStyle(.secondary)
              .lineLimit(1)
              .truncationMode(.middle)
          }
          Spacer(minLength: 0)
          Button {
            bundleIDs.remove(app.bundleID)
            notice = nil
          } label: {
            Image(systemName: "minus.circle")
          }
          .buttonStyle(.borderless)
          .help("Remove \(app.name)")
          .accessibilityLabel("Remove \(app.name) from \(title)")
        }
      }
      HStack {
        Button("Add App…", action: chooseApps)
        if let notice {
          Text(notice).foregroundStyle(.secondary)
        }
      }
    } header: {
      Text(title)
    } footer: {
      Text(footer)
    }
  }

  private var apps: [HiddenApp] {
    bundleIDs.map(HiddenApp.init(bundleID:))
      .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
  }

  private func chooseApps() {
    let panel = NSOpenPanel()
    panel.allowedContentTypes = [.application]
    panel.allowsMultipleSelection = true
    panel.directoryURL = Self.applicationsFolder
    panel.prompt = "Add"
    panel.message = "Choose the apps to add to \(title)."
    guard panel.runModal() == .OK else { return }
    var notices: [String] = []
    for url in panel.urls {
      let name = FileManager.default.displayName(atPath: url.path)
      guard let bundleID = Bundle(url: url)?.bundleIdentifier else {
        notices.append("\(name) has no bundle ID, so Tabby cannot hide it.")
        continue
      }
      if bundleIDs.insert(bundleID).inserted == false {
        notices.append("\(name) is already in this list.")
      }
    }
    notice = notices.isEmpty ? nil : notices.joined(separator: " ")
  }
}

private struct HiddenApp: Identifiable {
  let bundleID: String
  let name: String
  let icon: NSImage
  let isInstalled: Bool

  var id: String { bundleID }

  init(bundleID: String) {
    self.bundleID = bundleID
    if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
      name = FileManager.default.displayName(atPath: url.path)
        .replacingOccurrences(of: ".app", with: "")
      icon = NSWorkspace.shared.icon(forFile: url.path)
      isInstalled = true
    } else {
      name = bundleID
      icon = NSWorkspace.shared.icon(for: .applicationBundle)
      isInstalled = false
    }
  }
}
