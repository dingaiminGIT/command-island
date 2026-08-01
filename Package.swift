// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "CommandIsland",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "CommandIsland", targets: ["CommandIsland"])
    ],
    targets: [
        .executableTarget(
            name: "CommandIsland",
            resources: [.process("Resources")]
        )
    ]
)
