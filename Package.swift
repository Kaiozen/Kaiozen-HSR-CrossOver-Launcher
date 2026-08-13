// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "KaiozenHSRCrossOverPatcher",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "KaiozenHSRPatcher", targets: ["KaiozenHSRPatcher"])
    ],
    targets: [
        .target(name: "PatcherCore"),
        .executableTarget(name: "KaiozenHSRPatcher", dependencies: ["PatcherCore"]),
        .testTarget(name: "PatcherCoreTests", dependencies: ["PatcherCore"])
    ]
)
