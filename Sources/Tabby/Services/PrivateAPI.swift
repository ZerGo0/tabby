import ApplicationServices
import Darwin

@_silgen_name("_AXUIElementGetWindow") @discardableResult
func _AXUIElementGetWindow(_ element: AXUIElement, _ windowID: UnsafeMutablePointer<CGWindowID>)
  -> AXError

@_silgen_name("_AXUIElementCreateWithRemoteToken")
func _AXUIElementCreateWithRemoteToken(_ token: CFData) -> Unmanaged<AXUIElement>?

@_silgen_name("GetProcessForPID") @discardableResult
func GetProcessForPID(_ pid: pid_t, _ psn: UnsafeMutablePointer<ProcessSerialNumber>) -> OSStatus

enum SkyLight {
  private typealias SetFrontProcess = @convention(c) (
    UnsafeMutablePointer<ProcessSerialNumber>, CGWindowID, UInt32
  ) -> CGError
  private typealias PostEventRecord = @convention(c) (
    UnsafeMutablePointer<ProcessSerialNumber>, UnsafeMutablePointer<UInt8>
  ) -> CGError

  private static let userGeneratedMode: UInt32 = 0x200
  private static let eventRecordLength = 0xf8
  private static let eventRecordLengthOffset = 0x04
  private static let eventRecordTypeOffset = 0x08
  private static let makeKeyEventType: UInt8 = 0x01
  private static let eventRecordMaskRange = 0x20..<0x30
  private static let eventRecordFlagsOffset = 0x3a
  private static let eventRecordFlags: UInt8 = 0x10
  private static let eventRecordWindowOffset = 0x3c

  nonisolated(unsafe) private static let handle = dlopen(
    "/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_LAZY)
  private static let setFrontProcess: SetFrontProcess? = symbol("_SLPSSetFrontProcessWithOptions")
  private static let postEventRecord: PostEventRecord? = symbol("SLPSPostEventRecordTo")

  static func focus(pid: pid_t, windowID: CGWindowID) -> Bool {
    var psn = ProcessSerialNumber()
    guard GetProcessForPID(pid, &psn) == noErr, let setFrontProcess, let postEventRecord else {
      return false
    }
    guard setFrontProcess(&psn, windowID, userGeneratedMode) == .success else { return false }
    var record = makeKeyEventRecord(windowID: windowID)
    return record.withUnsafeMutableBufferPointer { postEventRecord(&psn, $0.baseAddress!) } == .success
  }

  private static func makeKeyEventRecord(windowID: CGWindowID) -> [UInt8] {
    var record = [UInt8](repeating: 0, count: eventRecordLength)
    record[eventRecordLengthOffset] = UInt8(eventRecordLength)
    record[eventRecordTypeOffset] = makeKeyEventType
    record[eventRecordFlagsOffset] = eventRecordFlags
    for index in eventRecordMaskRange { record[index] = 0xff }
    withUnsafeBytes(of: windowID.littleEndian) { bytes in
      record.replaceSubrange(
        eventRecordWindowOffset..<eventRecordWindowOffset + bytes.count, with: bytes)
    }
    return record
  }

  private static func symbol<T>(_ name: String) -> T? {
    guard let handle, let pointer = dlsym(handle, name) else { return nil }
    return unsafeBitCast(pointer, to: T.self)
  }
}
