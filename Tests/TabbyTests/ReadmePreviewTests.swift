import AppKit
import ImageIO
import SwiftUI
import UniformTypeIdentifiers
import XCTest

@testable import Tabby

@MainActor
final class ReadmePreviewTests: XCTestCase {
  private static let outputEnvironmentKey = "TABBY_PREVIEW_OUT"
  private static let scale: CGFloat = 4
  private static let layoutBounds = CGRect(x: 0, y: 0, width: 1920, height: 1080)
  private static let lightBackground = Color(.sRGB, white: 0.97)
  private static let darkBackground = Color(.sRGB, white: 0.16)
  private static let splitTop: CGFloat = 0.6
  private static let splitBottom: CGFloat = 0.4
  private static let dividerWidth: CGFloat = 1
  private static let dividerColor = CGColor(gray: 0.5, alpha: 0.6)
  private static let marginSide: CGFloat = 40
  private static let marginTop: CGFloat = 28
  private static let marginBottom: CGFloat = 52
  private static let shadowOffset: CGFloat = 12
  private static let shadowBlur: CGFloat = 28
  private static let shadowColor = CGColor(gray: 0, alpha: 0.35)

  private struct Sample {
    var bundleID: String
    var appName: String
    var title: String
    var isMinimized = false
    var isHidden = false
    var isWindowless = false
  }

  private static let samples = [
    Sample(bundleID: "com.mitchellh.ghostty", appName: "Ghostty", title: "swift build - ~/code/tabby"),
    Sample(
      bundleID: "com.apple.Safari", appName: "Safari",
      title: "ZerGo0/tabby: A small window switcher for macOS"),
    Sample(bundleID: "com.apple.dt.Xcode", appName: "Xcode", title: "Tabby - WindowTracker.swift"),
    Sample(bundleID: "com.apple.finder", appName: "Finder", title: "Downloads"),
    Sample(bundleID: "com.apple.Notes", appName: "Notes", title: "Ideas for the weekend trip"),
    Sample(
      bundleID: "com.apple.mail", appName: "Mail", title: "Inbox - 3 unread messages",
      isMinimized: true),
    Sample(bundleID: "com.apple.Music", appName: "Music", title: "Recently Added", isHidden: true),
    Sample(bundleID: "com.apple.iCal", appName: "Calendar", title: "", isWindowless: true),
  ]

  func testReadmePreview() throws {
    guard let output = ProcessInfo.processInfo.environment[Self.outputEnvironmentKey] else {
      throw XCTSkip("Set \(Self.outputEnvironmentKey) to write the README preview.")
    }
    let windows = Self.samples.enumerated().map { index, sample in
      SwitcherWindow(
        windowID: sample.isWindowless ? nil : CGWindowID(index + 1), pid: pid_t(index + 1),
        appName: sample.appName, bundleID: sample.bundleID, title: sample.title,
        isMinimized: sample.isMinimized, isHidden: sample.isHidden)
    }
    let icons = Dictionary(
      uniqueKeysWithValues: Self.samples.map { ($0.bundleID, Self.icon(for: $0.bundleID)) })
    let model = SwitcherModel()
    model.present(windows, backwards: false)
    let size = SwitcherLayout.size(for: windows.map(\.displayTitle), in: Self.layoutBounds)
    let light = try render(model, icons: icons, size: size, scheme: .light)
    let dark = try render(model, icons: icons, size: size, scheme: .dark)
    let preview = try compose(light: light, dark: dark, size: size)
    try write(preview, to: URL(fileURLWithPath: output))
  }

  private static func icon(for bundleID: String) -> NSImage {
    guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else {
      return NSWorkspace.shared.icon(for: .applicationBundle)
    }
    return NSWorkspace.shared.icon(forFile: url.path)
  }

  private func render(
    _ model: SwitcherModel, icons: [String: NSImage], size: CGSize, scheme: ColorScheme
  ) throws -> CGImage {
    let content = SwitcherList(
      model: model, icon: { icons[$0.bundleID ?? ""] ?? NSImage() }, onSelect: { _ in }
    )
    .frame(width: size.width, height: size.height, alignment: .top)
    .background(scheme == .dark ? Self.darkBackground : Self.lightBackground)
    .environment(\.colorScheme, scheme)
    let renderer = ImageRenderer(content: content)
    renderer.scale = Self.scale
    return try XCTUnwrap(renderer.cgImage)
  }

  private func compose(light: CGImage, dark: CGImage, size: CGSize) throws -> CGImage {
    let scale = Self.scale
    let width = Int((size.width + 2 * Self.marginSide) * scale)
    let height = Int((size.height + Self.marginTop + Self.marginBottom) * scale)
    let context = try XCTUnwrap(
      CGContext(
        data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
    let panel = CGRect(
      x: Self.marginSide * scale, y: Self.marginBottom * scale, width: size.width * scale,
      height: size.height * scale)
    let radius = SwitcherLayout.cornerRadius * scale
    let shape = CGPath(roundedRect: panel, cornerWidth: radius, cornerHeight: radius, transform: nil)

    context.saveGState()
    context.setShadow(
      offset: CGSize(width: 0, height: -Self.shadowOffset * scale), blur: Self.shadowBlur * scale,
      color: Self.shadowColor)
    context.addPath(shape)
    context.setFillColor(CGColor(gray: 1, alpha: 1))
    context.fillPath()
    context.restoreGState()

    let top = panel.minX + panel.width * Self.splitTop
    let bottom = panel.minX + panel.width * Self.splitBottom
    context.saveGState()
    context.addPath(shape)
    context.clip()
    context.draw(light, in: panel)
    context.beginPath()
    context.move(to: CGPoint(x: top, y: panel.maxY))
    context.addLine(to: CGPoint(x: panel.maxX, y: panel.maxY))
    context.addLine(to: CGPoint(x: panel.maxX, y: panel.minY))
    context.addLine(to: CGPoint(x: bottom, y: panel.minY))
    context.closePath()
    context.clip()
    context.draw(dark, in: panel)
    context.restoreGState()

    context.saveGState()
    context.addPath(shape)
    context.clip()
    context.setStrokeColor(Self.dividerColor)
    context.setLineWidth(Self.dividerWidth * scale)
    context.move(to: CGPoint(x: top, y: panel.maxY))
    context.addLine(to: CGPoint(x: bottom, y: panel.minY))
    context.strokePath()
    context.restoreGState()

    return try XCTUnwrap(context.makeImage())
  }

  private func write(_ image: CGImage, to url: URL) throws {
    try FileManager.default.createDirectory(
      at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
    let destination = try XCTUnwrap(
      CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil))
    CGImageDestinationAddImage(destination, image, nil)
    XCTAssertTrue(CGImageDestinationFinalize(destination))
  }
}
