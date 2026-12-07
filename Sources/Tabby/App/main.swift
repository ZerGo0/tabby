import AppKit

if CommandLine.arguments.contains("--list") {
  Task { await ListCommand.run() }
  dispatchMain()
}

let delegate = AppDelegate()
NSApplication.shared.delegate = delegate
NSApplication.shared.setActivationPolicy(.accessory)
NSApplication.shared.run()
