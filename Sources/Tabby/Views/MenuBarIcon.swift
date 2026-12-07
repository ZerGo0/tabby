import AppKit

enum MenuBarIcon {
  private static let size = NSSize(width: 18, height: 18)
  private static let designGrid: CGFloat = 24
  private static let lineWidth: CGFloat = 1.7
  private static let cornerRadius: CGFloat = 2
  private static let backCard = NSRect(x: 8, y: 5.5, width: 12, height: 10)
  private static let frontCard = NSRect(x: 4, y: 9, width: 13, height: 10.5)
  private static let selectedRowY: CGFloat = 14.2
  private static let selectedRowX: ClosedRange<CGFloat> = 7...14

  static func make() -> NSImage {
    let image = NSImage(size: size, flipped: true) { _ in
      guard let context = NSGraphicsContext.current else { return false }
      let scale = size.width / designGrid
      context.cgContext.scaleBy(x: scale, y: scale)
      NSColor.black.setStroke()
      stroke(roundedRect(backCard))
      context.compositingOperation = .clear
      roundedRect(frontCard).fill()
      context.compositingOperation = .sourceOver
      stroke(roundedRect(frontCard))
      let row = NSBezierPath()
      row.move(to: NSPoint(x: selectedRowX.lowerBound, y: selectedRowY))
      row.line(to: NSPoint(x: selectedRowX.upperBound, y: selectedRowY))
      row.lineCapStyle = .round
      stroke(row)
      return true
    }
    image.isTemplate = true
    image.accessibilityDescription = "Tabby"
    return image
  }

  private static func roundedRect(_ rect: NSRect) -> NSBezierPath {
    NSBezierPath(roundedRect: rect, xRadius: cornerRadius, yRadius: cornerRadius)
  }

  private static func stroke(_ path: NSBezierPath) {
    path.lineWidth = lineWidth
    path.lineJoinStyle = .round
    path.stroke()
  }
}
