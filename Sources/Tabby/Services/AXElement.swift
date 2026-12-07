import ApplicationServices

extension AXUIElement {
  func value(_ attribute: String) -> CFTypeRef? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(self, attribute as CFString, &value) == .success else {
      return nil
    }
    return value
  }

  func string(_ attribute: String) -> String? { value(attribute) as? String }

  func bool(_ attribute: String) -> Bool? { value(attribute) as? Bool }

  func element(_ attribute: String) -> AXUIElement? {
    guard let value = value(attribute), CFGetTypeID(value) == AXUIElementGetTypeID() else {
      return nil
    }
    return unsafeDowncast(value, to: AXUIElement.self)
  }

  func elements(_ attribute: String) -> [AXUIElement] {
    value(attribute) as? [AXUIElement] ?? []
  }

  var windowID: CGWindowID? {
    var windowID = CGWindowID(0)
    guard _AXUIElementGetWindow(self, &windowID) == .success, windowID != 0 else { return nil }
    return windowID
  }

  @discardableResult
  func perform(_ action: String) -> Bool {
    AXUIElementPerformAction(self, action as CFString) == .success
  }

  @discardableResult
  func set(_ attribute: String, _ value: CFTypeRef) -> Bool {
    AXUIElementSetAttributeValue(self, attribute as CFString, value) == .success
  }

  static func size(from value: CFTypeRef?) -> CGSize? {
    guard let value, CFGetTypeID(value) == AXValueGetTypeID() else { return nil }
    let axValue = unsafeDowncast(value, to: AXValue.self)
    var size = CGSize.zero
    guard AXValueGetType(axValue) == .cgSize, AXValueGetValue(axValue, .cgSize, &size) else {
      return nil
    }
    return size
  }
}
