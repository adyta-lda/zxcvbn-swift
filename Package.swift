// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "ZxcvbnSwift",
    platforms: [
        .iOS(.v16),
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "ZxcvbnSwift",
            targets: ["ZxcvbnSwift"]
        )
    ],
    targets: [
        .target(
            name: "ZxcvbnSwift",
            path: "Sources/ZxcvbnSwift",
            resources: [
                .process("Dictionaries/Resources")
            ]
        ),
        .testTarget(
            name: "ZxcvbnSwiftTests",
            dependencies: ["ZxcvbnSwift"],
            path: "Tests/ZxcvbnSwiftTests"
        )
    ]
)
