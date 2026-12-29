// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ArsivCanavari",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "ArsivCanavari", targets: ["ArsivCanavari"]),
        .library(name: "ArsivCanavariCore", targets: ["ArsivCanavariCore"])
    ],
    targets: [
        .target(name: "ArsivCanavariCore"),
        .executableTarget(name: "ArsivCanavari", dependencies: ["ArsivCanavariCore"]),
        .testTarget(name: "ArsivCanavariCoreTests", dependencies: ["ArsivCanavariCore"])
    ]
)
