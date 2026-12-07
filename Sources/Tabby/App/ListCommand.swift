import AppKit

@MainActor
enum ListCommand {
  static func run() async -> Never {
    guard AXIsProcessTrusted() else {
      FileHandle.standardError.write(Data("Tabby needs Accessibility access.\n".utf8))
      exit(1)
    }
    let clock = ContinuousClock()
    let tracker = WindowTracker(store: SettingsStore())
    let startup = await clock.measure {
      tracker.start()
      await tracker.discoverOffSpaceWindows()
    }
    var windows: [SwitcherWindow] = []
    let snapshot = clock.measure { windows = tracker.snapshot() }
    let report = Report(
      startupMilliseconds: milliseconds(startup), snapshotMilliseconds: milliseconds(snapshot),
      windows: windows)
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    FileHandle.standardOutput.write((try? encoder.encode(report)) ?? Data())
    FileHandle.standardOutput.write(Data("\n".utf8))
    exit(0)
  }

  private struct Report: Encodable {
    var startupMilliseconds: Int
    var snapshotMilliseconds: Int
    var windows: [SwitcherWindow]
  }

  private static func milliseconds(_ duration: Duration) -> Int {
    Int(duration / .milliseconds(1))
  }
}
