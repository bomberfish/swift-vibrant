// swift-tools-version:5.5

import PackageDescription

let package = Package(
    name: "SwiftVibrant",
    platforms: [
        .iOS(.v13),
        .macOS(.v10_15),
    ],
    products: [
        .library(
            name: "SwiftVibrant",
            targets: ["SwiftVibrant"]
        )
    ],
    dependencies: [],
    targets: [
        .target(
            name: "SwiftVibrant",
            dependencies: [],
            path: "swiftVibrant"
        ),
        .testTarget(
            name: "SwiftVibrantTests",
            dependencies: ["SwiftVibrant"],
            path: "Tests/SwiftVibrantTests"
        ),
    ]
)
