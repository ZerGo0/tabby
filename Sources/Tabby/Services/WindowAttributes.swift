import ApplicationServices

struct WindowAttributes {
  enum ReadResult {
    case valid(WindowAttributes)
    case unavailable
    case destroyed
  }

  static let fullscreenAttribute = "AXFullScreen"
  private static let tabGroupRole = "AXTabGroup"
  private static let names = [
    kAXTitleAttribute, kAXSubroleAttribute, kAXSizeAttribute, kAXMinimizedAttribute,
    fullscreenAttribute, kAXChildrenAttribute,
  ]

  var title: String
  var subrole: String?
  var size: CGSize?
  var isMinimized: Bool
  var isFullscreen: Bool
  var children: [AXUIElement]

  var tabTitles: [String]? {
    guard let tabGroup = children.first(where: { $0.string(kAXRoleAttribute) == Self.tabGroupRole })
    else { return nil }
    let tabs = tabGroup.elements(kAXTabsAttribute)
    let titles = (tabs.isEmpty ? tabGroup.elements(kAXChildrenAttribute) : tabs)
      .compactMap { $0.string(kAXTitleAttribute) }
    return titles.count > 1 ? titles : nil
  }

  static func read(_ element: AXUIElement) -> ReadResult {
    var values: CFArray?
    let result = AXUIElementCopyMultipleAttributeValues(
      element, names as CFArray, AXCopyMultipleAttributeOptions(rawValue: 0), &values)
    switch result {
    case .success: break
    case .invalidUIElement: return .destroyed
    default: return .unavailable
    }
    guard let values = values as? [AnyObject], values.count == names.count else {
      return .unavailable
    }
    return .valid(
      WindowAttributes(
        title: values[0] as? String ?? "",
        subrole: values[1] as? String,
        size: AXUIElement.size(from: values[2]),
        isMinimized: values[3] as? Bool ?? false,
        isFullscreen: values[4] as? Bool ?? false,
        children: values[5] as? [AXUIElement] ?? []
      ))
  }
}
