// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Benshi",
    platforms: [.macOS(.v26)],
    products: [
        .executable(name: "Benshi", targets: ["Benshi"]),
        .executable(name: "benshi-cli", targets: ["BenshiCLI"]),
    ],
    dependencies: [
        .package(
            url: "https://github.com/FluidInference/FluidAudio.git",
            exact: "0.18.6",
            traits: []
        )
    ],
    targets: [
        .target(
            name: "BenshiCore",
            dependencies: [
                .product(name: "FluidAudio", package: "FluidAudio")
            ],
            path: "Sources/BenshiCore"
        ),
        .executableTarget(
            name: "Benshi",
            dependencies: ["BenshiCore"],
            path: "Sources/Benshi"
        ),
        .executableTarget(
            name: "BenshiCLI",
            dependencies: ["BenshiCore"],
            path: "Sources/BenshiCLI"
        ),
    ]
)
