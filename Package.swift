// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Whispers",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "Whispers", targets: ["Whispers"]), .library(name: "WhispersCore", targets: ["WhispersCore"])],
    targets: [
        .target(name: "WhispersCore"),
        .executableTarget(name: "Whispers", dependencies: ["WhispersCore"], path: "Sources/Whispers")
    ]
)
