// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "StoicCore",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(name: "StoicCore", targets: ["StoicCore"])
    ],
    targets: [
        .target(
            name: "StoicCore",
            resources: [
                .copy("Resources/canon.json")
            ]
        ),
        .testTarget(
            name: "StoicCoreTests",
            dependencies: ["StoicCore"]
        )
    ]
)
