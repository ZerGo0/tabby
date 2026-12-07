import Observation

@MainActor
@Observable
final class SwitcherModel {
  private(set) var items: [SwitcherWindow] = []
  private(set) var selectedIndex = 0

  var selected: SwitcherWindow? {
    items.indices.contains(selectedIndex) ? items[selectedIndex] : nil
  }

  func present(_ items: [SwitcherWindow], backwards: Bool) {
    self.items = items
    if backwards {
      selectedIndex = max(items.count - 1, 0)
    } else {
      selectedIndex = items.count > 1 ? 1 : 0
    }
  }

  func replace(_ items: [SwitcherWindow]) {
    self.items = items
    selectedIndex = min(selectedIndex, max(items.count - 1, 0))
  }

  func move(by offset: Int) {
    guard !items.isEmpty else { return }
    selectedIndex = ((selectedIndex + offset) % items.count + items.count) % items.count
  }

  func select(_ index: Int) {
    guard items.indices.contains(index) else { return }
    selectedIndex = index
  }
}
