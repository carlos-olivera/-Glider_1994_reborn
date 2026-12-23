// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "AvioncitoCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "AvioncitoCore", targets: ["AvioncitoCore"])],
    targets: [
        .target(name: "AvioncitoCore", resources: [.process("Resources")]),
        .executableTarget(name: "levels", dependencies: ["AvioncitoCore"]),
        .testTarget(name: "AvioncitoCoreTests", dependencies: ["AvioncitoCore"]),
    ]
)
