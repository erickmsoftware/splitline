// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SplitlineCore",
    platforms: [
        .iOS(.v18),
        .watchOS(.v11),
        .macOS(.v15)
    ],
    products: [
        .library(
            name: "SplitlineCore",
            targets: ["SplitlineCore"]
        )
    ],
    targets: [
        .target(
            name: "SplitlineCore",
            path: "Sources/SplitlineCore"
        ),
        .testTarget(
            name: "SplitlineCoreTests",
            dependencies: ["SplitlineCore"],
            path: "Tests/SplitlineCoreTests"
        )
    ]
)
