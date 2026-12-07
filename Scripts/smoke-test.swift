import AppKit
import ApplicationServices
import Carbon.HIToolbox

@_silgen_name("_AXUIElementGetWindow")
func _AXUIElementGetWindow(_ element: AXUIElement, _ windowID: UnsafeMutablePointer<CGWindowID>)
  -> AXError

let arguments = CommandLine.arguments
guard arguments.count >= 2 else {
  print("Usage: swift Scripts/smoke-test.swift <Tabby binary> [screenshot.png]")
  exit(2)
}
let binary = arguments[1]
let screenshotPath = arguments.count > 2 ? arguments[2] : nil
let eventTimeout: TimeInterval = 5
let keyDelay: useconds_t = 40_000
let settleDelay: TimeInterval = 0.6

final class TraceReader {
  private let lock = NSLock()
  private var buffer = ""
  private var events: [[String: Any]] = []

  func append(_ data: Data) {
    lock.lock()
    defer { lock.unlock() }
    buffer += String(decoding: data, as: UTF8.self)
    while let newline = buffer.firstIndex(of: "\n") {
      let line = String(buffer[..<newline])
      buffer.removeSubrange(...newline)
      if let object = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any] {
        events.append(object)
      } else if !line.isEmpty {
        print("tabby: \(line)")
      }
    }
  }

  func next(_ name: String) -> [String: Any]? {
    let deadline = Date().addingTimeInterval(eventTimeout)
    while Date() < deadline {
      lock.lock()
      if let index = events.firstIndex(where: { $0["event"] as? String == name }) {
        let event = events.remove(at: index)
        lock.unlock()
        return event
      }
      lock.unlock()
      RunLoop.current.run(until: Date().addingTimeInterval(0.05))
    }
    return nil
  }

  func clear() {
    lock.lock()
    events.removeAll()
    lock.unlock()
  }
}

let source = CGEventSource(stateID: .hidSystemState)

func post(_ key: Int, down: Bool, flags: CGEventFlags) {
  let event = CGEvent(keyboardEventSource: source, virtualKey: CGKeyCode(key), keyDown: down)!
  event.flags = flags
  event.post(tap: .cghidEventTap)
  usleep(keyDelay)
}

func tap(_ key: Int, flags: CGEventFlags) {
  post(key, down: true, flags: flags)
  post(key, down: false, flags: flags)
}

func focusedWindow() -> (pid: pid_t, windowID: CGWindowID?) {
  let app = NSWorkspace.shared.frontmostApplication!
  let element = AXUIElementCreateApplication(app.processIdentifier)
  var value: CFTypeRef?
  var windowID = CGWindowID(0)
  if AXUIElementCopyAttributeValue(element, kAXFocusedWindowAttribute as CFString, &value)
    == .success, let value
  {
    _AXUIElementGetWindow(value as! AXUIElement, &windowID)
  }
  return (app.processIdentifier, windowID == 0 ? nil : windowID)
}

var failures = 0
func check(_ condition: Bool, _ message: String) {
  print("\(condition ? "PASS" : "FAIL") \(message)")
  if !condition { failures += 1 }
}

let reader = TraceReader()
let process = Process()
process.executableURL = URL(fileURLWithPath: binary)
process.arguments = ["-shortcutModifiers", "(control)", "-trace", "YES"]
let pipe = Pipe()
process.standardError = pipe
pipe.fileHandleForReading.readabilityHandler = { reader.append($0.availableData) }
try process.run()
defer { process.terminate() }

guard reader.next("ready") != nil else {
  print("FAIL Tabby did not report ready")
  exit(1)
}

let control = CGEventFlags.maskControl

func switchOnce(screenshot: String?) -> (shown: [String: Any]?, focus: [String: Any]?) {
  reader.clear()
  post(kVK_Control, down: true, flags: control)
  tap(kVK_Tab, flags: control)
  let shown = reader.next("shown")
  if let screenshot, let frame = shown?["frame"] as? [Double] {
    let region = frame.map { String(Int($0)) }.joined(separator: ",")
    let capture = Process()
    capture.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
    capture.arguments = ["-x", "-R", region, screenshot]
    try? capture.run()
    capture.waitUntilExit()
  }
  post(kVK_Control, down: false, flags: [])
  let focus = reader.next("focus")
  RunLoop.current.run(until: Date().addingTimeInterval(settleDelay))
  return (shown, focus)
}

func windowID(_ object: Any?) -> CGWindowID? {
  (object as? NSNumber).map { CGWindowID($0.uint32Value) }
}

let original = focusedWindow()
print("Start: pid \(original.pid), window \(original.windowID.map(String.init) ?? "none")")

let first = switchOnce(screenshot: screenshotPath)
let items = first.shown?["items"] as? [[String: Any]] ?? []
check(first.shown != nil, "switcher opens on hold + Tab (\(items.count) items)")
check(first.shown?["selected"] as? Int == 1, "second item is selected first")
check(windowID(items.first?["windowID"]) == original.windowID, "current window is listed first")
let target = items.count > 1 ? items[1] : [:]
check(windowID(first.focus?["windowID"]) == windowID(target["windowID"]), "release focuses the selected item")
let afterFirst = focusedWindow()
check(
  afterFirst.pid == target["pid"] as? pid_t
    && afterFirst.windowID == windowID(target["windowID"]),
  "macOS reports the selected window as focused (\(target["title"] ?? "?"))")

let second = switchOnce(screenshot: nil)
let afterSecond = focusedWindow()
check(windowID(second.focus?["windowID"]) == original.windowID, "second switch returns to the previous window")
check(afterSecond.windowID == original.windowID, "macOS reports the original window as focused again")

reader.clear()
post(kVK_Control, down: true, flags: control)
post(kVK_Shift, down: true, flags: [control, .maskShift])
tap(kVK_Tab, flags: [control, .maskShift])
let backwards = reader.next("shown")
post(kVK_Shift, down: false, flags: control)
let backwardsCount = (backwards?["items"] as? [Any])?.count ?? 0
check(backwards?["selected"] as? Int == backwardsCount - 1, "hold + Shift + Tab selects the last item")
tap(kVK_Escape, flags: control)
check(reader.next("cancel") != nil, "Escape cancels")
post(kVK_Control, down: false, flags: [])
RunLoop.current.run(until: Date().addingTimeInterval(settleDelay))
check(reader.next("focus") == nil, "releasing after Escape does not switch")
let afterCancel = focusedWindow()
check(
  afterCancel.pid == original.pid && afterCancel.windowID == original.windowID,
  "focus is unchanged after cancel (pid \(afterCancel.pid), window \(afterCancel.windowID.map(String.init) ?? "none"))")

print(failures == 0 ? "All smoke checks passed" : "\(failures) smoke checks failed")
exit(failures == 0 ? 0 : 1)
