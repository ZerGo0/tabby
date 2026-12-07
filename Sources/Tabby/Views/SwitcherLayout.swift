import AppKit

enum SwitcherLayout {
  static let fontSize: CGFloat = 13
  static let iconSize: CGFloat = 18
  static let rowHeight: CGFloat = 26
  static let rowSpacing: CGFloat = 2
  static let rowPadding: CGFloat = 8
  static let rowCornerRadius: CGFloat = 6
  static let iconSpacing: CGFloat = 8
  static let statusWidth: CGFloat = 40
  static let padding: CGFloat = 8
  static let cornerRadius: CGFloat = 12
  static let minimumWidth: CGFloat = 320
  static let maximumWidthFraction: CGFloat = 0.5
  static let maximumHeightFraction: CGFloat = 0.8

  static func size(for titles: [String], in visibleFrame: CGRect) -> CGSize {
    let font = NSFont.systemFont(ofSize: fontSize)
    let longest = titles.map { ($0 as NSString).size(withAttributes: [.font: font]).width }.max() ?? 0
    let contentWidth = longest + iconSize + iconSpacing + statusWidth + 2 * (rowPadding + padding)
    let width = min(
      max(contentWidth.rounded(.up), minimumWidth), visibleFrame.width * maximumWidthFraction)
    let rows = CGFloat(titles.count)
    let contentHeight = rows * rowHeight + max(rows - 1, 0) * rowSpacing + 2 * padding
    let height = min(contentHeight, visibleFrame.height * maximumHeightFraction)
    return CGSize(width: width, height: height)
  }
}
