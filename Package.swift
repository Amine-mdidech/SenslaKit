// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "SenslaKit",
    platforms: [
        .iOS(.v16),
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "SenslaKit",
            targets: ["SenslaKit"]
        ),
    ],
    targets: [
        .target(
            name: "SenslaKit"
        ),
        .testTarget(
            name: "SenslaKitTests",
            dependencies: ["SenslaKit"]
        )
    ],
    swiftLanguageModes: [.v6]
)
