// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "NotchDock",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(name: "NotchDockCore", targets: ["NotchDockCore"]),
        .executable(name: "NotchDock", targets: ["NotchDock"])
    ],
    targets: [
        .target(
            name: "NotchDockCore",
            path: "Sources/NotchDockCore"
        ),
        .executableTarget(
            name: "NotchDock",
            dependencies: ["NotchDockCore"],
            path: "Sources/NotchDockApp"
        ),
        .testTarget(
            name: "NotchDockCoreTests",
            dependencies: ["NotchDockCore"],
            path: "Tests/NotchDockCoreTests"
        )
    ]
)
