// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PocketDockKit",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(name: "PocketDockKit", targets: ["PocketDockKit"])
    ],
    targets: [
        .target(name: "PocketDockKit"),
        .testTarget(name: "PocketDockKitTests", dependencies: ["PocketDockKit"])
    ]
)
