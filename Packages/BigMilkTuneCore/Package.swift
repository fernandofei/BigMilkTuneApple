// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "BigMilkTuneCore",
    platforms: [
        .iOS(.v15),
        .macOS(.v13),
        .watchOS(.v9)
    ],
    products: [
        .library(
            name: "BigMilkTuneCore",
            targets: ["BigMilkTuneCore"]
        )
    ],
    targets: [
        .target(
            name: "BigMilkTuneCore",
            dependencies: []
        ),
        .testTarget(
            name: "BigMilkTuneCoreTests",
            dependencies: ["BigMilkTuneCore"]
        )
    ]
)
