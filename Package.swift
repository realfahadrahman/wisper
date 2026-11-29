// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Wisper",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "Wisper", targets: ["Wisper"]), .library(name: "WhispersCore", targets: ["WhispersCore"])],
    targets: [
        .target(name: "WhispersCore"),
        .executableTarget(name: "Wisper", dependencies: ["WhispersCore"], path: "Sources/Whispers")
    ]
)
