// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SkydiveLaunchpad",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "SkydiveLaunchpad", targets: ["SkydiveLaunchpad"])
    ],
    targets: [
        .executableTarget(name: "SkydiveLaunchpad")
    ]
)
