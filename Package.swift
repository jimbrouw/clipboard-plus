// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ClipboardPlus",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "ClipboardPlus",
            path: "Sources"
        )
    ]
)
