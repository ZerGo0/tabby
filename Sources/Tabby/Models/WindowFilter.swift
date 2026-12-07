import ApplicationServices

enum WindowFilter {
  static let subroles: Set<String> = [kAXStandardWindowSubrole, kAXDialogSubrole]
  static let minimumSize = CGSize(width: 100, height: 50)

  static func isSwitchable(subrole: String?, size: CGSize?) -> Bool {
    guard let subrole, subroles.contains(subrole), let size else { return false }
    return isLargeEnough(size)
  }

  static func isLargeEnough(_ size: CGSize) -> Bool {
    size.width > minimumSize.width && size.height > minimumSize.height
  }
}
