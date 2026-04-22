// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "HumanTokens",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "HumanTokensCore",
            targets: ["HumanTokensCore"]
        ),
        .executable(
            name: "HumanTokensApp",
            targets: ["HumanTokensApp"]
        )
    ],
    targets: [
        .target(
            name: "HumanTokensCore"
        ),
        .executableTarget(
            name: "HumanTokensApp",
            dependencies: ["HumanTokensCore"]
        ),
        .testTarget(
            name: "HumanTokensCoreTests",
            dependencies: ["HumanTokensCore"]
        )
    ]
)
