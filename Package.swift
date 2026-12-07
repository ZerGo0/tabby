// swift-tools-version: 6.4

import PackageDescription

let package = Package(
  name: "tabby",
  platforms: [.macOS(.v15)],
  products: [
    .executable(name: "Tabby", targets: ["Tabby"])
  ],
  targets: [
    .executableTarget(
      name: "Tabby",
      linkerSettings: [
        .linkedFramework("AppKit"),
        .linkedFramework("ApplicationServices"),
        .linkedFramework("Carbon"),
        .linkedFramework("ServiceManagement"),
      ]
    ),
    .testTarget(name: "TabbyTests", dependencies: ["Tabby"]),
  ]
)
