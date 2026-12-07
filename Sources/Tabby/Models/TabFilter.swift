enum TabFilter {
  static func inactiveTabIndices(titles: [String], tabGroups: [[String]?]) -> Set<Int> {
    var hidden = Set<Int>()
    for (activeIndex, tabs) in tabGroups.enumerated() {
      guard let tabs, tabs.count > 1 else { continue }
      var remaining = tabs
      if let ownTab = remaining.firstIndex(of: titles[activeIndex]) {
        remaining.remove(at: ownTab)
      }
      for title in remaining {
        let sibling = titles.indices.first { index in
          index != activeIndex && !hidden.contains(index) && tabGroups[index] == nil
            && titles[index] == title
        }
        if let sibling { hidden.insert(sibling) }
      }
    }
    return hidden
  }
}
