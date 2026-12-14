// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Reclaim",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "ReclaimApp", targets: ["ReclaimApp"]),
        .executable(name: "reclaim", targets: ["reclaim"]),
    ],
    targets: [
        .target(name: "ReclaimCore"),
        .testTarget(name: "ReclaimTests", dependencies: ["ReclaimCore", "ReclaimApp"]),
        .executableTarget(name: "ReclaimApp", dependencies: ["ReclaimCore"]),
        .executableTarget(name: "reclaim", dependencies: ["ReclaimCore"]),
    ]
)
