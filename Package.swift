// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "SwipeActions",
    platforms: [
        .iOS(.v17),
        // macOS only so `swift test` runs on CI; the modifier is made for iPhone and iPad.
        .macOS(.v14),
    ],
    products: [
        .library(name: "SwipeActions", targets: ["SwipeActions"]),
    ],
    targets: [
        .target(name: "SwipeActions"),
        .testTarget(name: "SwipeActionsTests", dependencies: ["SwipeActions"]),
    ]
)
