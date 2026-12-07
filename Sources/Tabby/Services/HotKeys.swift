import AppKit
import Carbon.HIToolbox

@MainActor
final class HotKeys {
  enum Action: UInt32 {
    case next = 1
    case previous = 2
  }

  var onAction: ((Action) -> Void)?
  var onFlagsChanged: ((NSEvent.ModifierFlags) -> Void)?
  var onKeyDown: ((NSEvent) -> Bool)?

  private static let signature: OSType = 0x5441_4259

  private var hotKeyRefs: [EventHotKeyRef] = []
  private var eventHandler: EventHandlerRef?
  private var monitors: [Any] = []

  func start(hold: HoldModifier) throws {
    var eventType = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
    InstallEventHandler(
      GetApplicationEventTarget(), Self.eventHandlerCallback, 1, &eventType,
      Unmanaged.passUnretained(self).toOpaque(), &eventHandler)
    try register(.next, modifiers: hold.carbonModifiers)
    try register(.previous, modifiers: hold.carbonModifiers | UInt32(shiftKey))

    let global = NSEvent.addGlobalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
      let flags = event.modifierFlags
      MainActor.assumeIsolated { self?.onFlagsChanged?(flags) }
    }
    let localFlags = NSEvent.addLocalMonitorForEvents(matching: .flagsChanged) { [weak self] event in
      let flags = event.modifierFlags
      MainActor.assumeIsolated { self?.onFlagsChanged?(flags) }
      return event
    }
    let localKeys = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
      let consumed = MainActor.assumeIsolated { self?.onKeyDown?(event) ?? false }
      return consumed ? nil : event
    }
    monitors = [global, localFlags, localKeys].compactMap { $0 }
  }

  private func register(_ action: Action, modifiers: UInt32) throws {
    var ref: EventHotKeyRef?
    let status = RegisterEventHotKey(
      UInt32(kVK_Tab), modifiers, EventHotKeyID(signature: Self.signature, id: action.rawValue),
      GetApplicationEventTarget(), 0, &ref)
    guard status == noErr, let ref else {
      throw NSError(
        domain: NSOSStatusErrorDomain, code: Int(status),
        userInfo: [NSLocalizedDescriptionKey: "The switcher shortcut is unavailable."])
    }
    hotKeyRefs.append(ref)
  }

  private static let eventHandlerCallback: EventHandlerUPP = { _, event, userData in
    guard let event, let userData else { return OSStatus(eventNotHandledErr) }
    var identifier = EventHotKeyID()
    let status = GetEventParameter(
      event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil,
      MemoryLayout<EventHotKeyID>.size, nil, &identifier)
    guard status == noErr, identifier.signature == signature,
      let action = Action(rawValue: identifier.id)
    else { return OSStatus(eventNotHandledErr) }
    let instance = Unmanaged<HotKeys>.fromOpaque(userData).takeUnretainedValue()
    MainActor.assumeIsolated { instance.onAction?(action) }
    return noErr
  }
}
