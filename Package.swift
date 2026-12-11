// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PostPeak",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(name: "PostPeak"),
        .testTarget(name: "PostPeakTests", dependencies: ["PostPeak"]),
    ]
)
