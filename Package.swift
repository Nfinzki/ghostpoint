// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "Ghostpoint",
    defaultLocalization: "en",
    platforms: [.macOS(.v14)],
    dependencies: [
        .package(url: "https://github.com/sindresorhus/KeyboardShortcuts", from: "3.1.0"),
    ],
    targets: [
        // Pure hide/reveal/watcher logic. No AppKit, fully unit-tested.
        .target(name: "GhostpointCore"),
        // The menu bar app: SwiftUI UI + thin AppKit/CoreGraphics adapters.
        .executableTarget(
            name: "Ghostpoint",
            dependencies: ["GhostpointCore", "KeyboardShortcuts"],
            resources: [.process("Resources")]
        ),
        .testTarget(name: "GhostpointCoreTests", dependencies: ["GhostpointCore"]),
    ]
)
