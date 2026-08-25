// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "INODE",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "CleanCore"),
        .executableTarget(name: "INODE", dependencies: ["CleanCore"]),
        .testTarget(name: "CleanCoreTests", dependencies: ["CleanCore"]),
    ]
)
