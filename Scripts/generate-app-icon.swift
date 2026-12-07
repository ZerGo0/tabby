#!/usr/bin/env swift
import AppKit
import Foundation

private let canvasSize = 1024
private let projectRoot = URL(fileURLWithPath: #filePath)
  .deletingLastPathComponent()
  .deletingLastPathComponent()
private let foregroundURL =
  projectRoot
  .appendingPathComponent("Resources/AppIcon.icon/Assets/Foreground.png")

private let backCardOpacity: CGFloat = 0.3
private let middleCardOpacity: CGFloat = 0.55
private let rowColor = NSColor(srgbRed: 0.80, green: 0.84, blue: 0.88, alpha: 1)
private let fadedRowColor = NSColor(srgbRed: 0.89, green: 0.91, blue: 0.94, alpha: 1)
private let selectionColor = NSColor(srgbRed: 0.15, green: 0.39, blue: 0.92, alpha: 1)

private struct Row {
  var y: CGFloat
  var width: CGFloat
  var isSelected = false
  var isFaded = false
}

private func fill(_ rect: NSRect, radius: CGFloat, _ color: NSColor) {
  color.setFill()
  NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
}

private func drawStack() {
  fill(NSRect(x: 286, y: 158, width: 558, height: 461), radius: 58, .white.withAlphaComponent(backCardOpacity))
  fill(NSRect(x: 214, y: 255, width: 582, height: 485), radius: 61, .white.withAlphaComponent(middleCardOpacity))
  fill(NSRect(x: 121, y: 352, width: 643, height: 522), radius: 66, .white)

  let rows = [
    Row(y: 449, width: 364),
    Row(y: 578, width: 412, isSelected: true),
    Row(y: 706, width: 291),
    Row(y: 801, width: 340, isFaded: true),
  ]
  for row in rows {
    if row.isSelected {
      fill(NSRect(x: 153, y: row.y - 51, width: 580, height: 102), radius: 32, selectionColor)
    }
    let color = row.isSelected ? NSColor.white : (row.isFaded ? fadedRowColor : rowColor)
    fill(NSRect(x: 177, y: row.y - 29, width: 58, height: 58), radius: 29, color)
    fill(NSRect(x: 260, y: row.y - 16, width: row.width, height: 32), radius: 16, color)
  }
}

private func renderForeground() throws -> Data {
  guard
    let bitmap = NSBitmapImageRep(
      bitmapDataPlanes: nil,
      pixelsWide: canvasSize,
      pixelsHigh: canvasSize,
      bitsPerSample: 8,
      samplesPerPixel: 4,
      hasAlpha: true,
      isPlanar: false,
      colorSpaceName: .deviceRGB,
      bitmapFormat: [],
      bytesPerRow: 0,
      bitsPerPixel: 0
    )
  else {
    throw CocoaError(.fileWriteUnknown)
  }

  let bounds = NSRect(x: 0, y: 0, width: canvasSize, height: canvasSize)
  guard let context = NSGraphicsContext(bitmapImageRep: bitmap) else {
    throw CocoaError(.fileWriteUnknown)
  }

  NSGraphicsContext.saveGraphicsState()
  NSGraphicsContext.current = context
  context.imageInterpolation = .high
  context.cgContext.clear(bounds)
  context.cgContext.translateBy(x: 0, y: CGFloat(canvasSize))
  context.cgContext.scaleBy(x: 1, y: -1)
  drawStack()
  context.flushGraphics()
  NSGraphicsContext.restoreGraphicsState()

  guard let data = bitmap.representation(using: .png, properties: [:]) else {
    throw CocoaError(.fileWriteUnknown)
  }
  return data
}

do {
  let data = try renderForeground()
  try FileManager.default.createDirectory(
    at: foregroundURL.deletingLastPathComponent(), withIntermediateDirectories: true)
  try data.write(to: foregroundURL, options: .atomic)
  print("Generated \(foregroundURL.path)")
} catch {
  fputs("Could not generate app icon artwork: \(error.localizedDescription)\n", stderr)
  exit(1)
}
