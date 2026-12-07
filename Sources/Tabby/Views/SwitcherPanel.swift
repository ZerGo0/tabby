import AppKit
import SwiftUI

@MainActor
final class SwitcherPanel: NSPanel {
  init(model: SwitcherModel, onSelect: @escaping (Int) -> Void) {
    super.init(
      contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
      defer: false)
    isFloatingPanel = true
    level = .popUpMenu
    collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient, .ignoresCycle]
    backgroundColor = .clear
    isOpaque = false
    hasShadow = true
    hidesOnDeactivate = false
    isReleasedWhenClosed = false
    animationBehavior = .none

    let background = NSVisualEffectView()
    background.material = .popover
    background.blendingMode = .behindWindow
    background.state = .active
    background.wantsLayer = true
    background.layer?.cornerRadius = SwitcherLayout.cornerRadius
    background.layer?.masksToBounds = true

    let hosting = NSHostingView(rootView: SwitcherView(model: model, onSelect: onSelect))
    hosting.sizingOptions = []
    hosting.translatesAutoresizingMaskIntoConstraints = false
    background.addSubview(hosting)
    NSLayoutConstraint.activate([
      hosting.leadingAnchor.constraint(equalTo: background.leadingAnchor),
      hosting.trailingAnchor.constraint(equalTo: background.trailingAnchor),
      hosting.topAnchor.constraint(equalTo: background.topAnchor),
      hosting.bottomAnchor.constraint(equalTo: background.bottomAnchor),
    ])
    contentView = background
  }

  override var canBecomeKey: Bool { true }

  func present(_ windows: [SwitcherWindow], on screen: NSScreen) {
    let visibleFrame = screen.visibleFrame
    let size = SwitcherLayout.size(for: windows.map(\.displayTitle), in: visibleFrame)
    let origin = CGPoint(
      x: (visibleFrame.midX - size.width / 2).rounded(),
      y: (visibleFrame.midY - size.height / 2).rounded())
    setFrame(CGRect(origin: origin, size: size), display: true)
    makeKeyAndOrderFront(nil)
  }
}
