// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "CodexBar",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "CodexBarCore",
            targets: ["CodexBarCore"]
        ),
        .executable(
            name: "CodexBarApp",
            targets: ["CodexBarApp"]
        )
    ],
    targets: [
        .target(
            name: "CodexBarCore"
        ),
        .executableTarget(
            name: "CodexBarApp",
            dependencies: ["CodexBarCore"]
        ),
        .testTarget(
            name: "CodexBarCoreTests",
            dependencies: ["CodexBarCore"]
        )
    ]
)
