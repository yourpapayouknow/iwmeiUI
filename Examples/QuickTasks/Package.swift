// swift-tools-version: 6.0
import PackageDescription

let ui: Target.Dependency = .product(name: "IwmeiUI", package: "iwmeiUI")

let package = Package(
    name: "QuickTasks",
    platforms: [.macOS(.v14)],
    dependencies: [.package(path: "../..")],
    targets: [
        .executableTarget(name: "QuickTasks", dependencies: [ui]),
        .testTarget(name: "QuickTasksTests", dependencies: ["QuickTasks", ui])
    ]
)
