// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "KlaviaturaCore",
    platforms: [.macOS(.v26)],
    products: [
        .library(name: "KlaviaturaCore", targets: ["KlaviaturaCore"])
    ],
    targets: [
        .target(name: "KlaviaturaCore"),
        .testTarget(name: "KlaviaturaCoreTests", dependencies: ["KlaviaturaCore"]),
    ]
)
