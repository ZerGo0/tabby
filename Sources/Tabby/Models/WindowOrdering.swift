import CoreGraphics

enum WindowOrdering {
  static func ordered(
    _ windows: [SwitcherWindow],
    windowRecency: [CGWindowID],
    appRecency: [pid_t]
  ) -> [SwitcherWindow] {
    let windowRank = ranks(windowRecency)
    let appRank = ranks(appRecency)
    func key(_ window: SwitcherWindow) -> (Int, Int, Int) {
      let appPosition = appRank[window.pid] ?? Int.max
      guard let windowID = window.windowID else { return (2, appPosition, Int(window.pid)) }
      if let rank = windowRank[windowID] { return (0, rank, 0) }
      return (1, appPosition, -Int(windowID))
    }
    return windows.sorted { key($0) < key($1) }
  }

  private static func ranks<T: Hashable>(_ items: [T]) -> [T: Int] {
    Dictionary(items.enumerated().map { ($1, $0) }, uniquingKeysWith: min)
  }
}
