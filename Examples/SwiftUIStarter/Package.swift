// swift-tools-version: 6.0
import PackageDescription

let ui: Target.Dependency = .product(name: "IwmeiUISwiftUI", package: "iwmeiUI")

let package = Package(
    name: "SwiftUIStarter",
    platforms: [.macOS(.v14)],
    dependencies: [.package(path: "../..")],
    targets: [
        .executableTarget(name: "SwiftUIStarter", dependencies: [ui]),
        .testTarget(name: "SwiftUIStarterTests", dependencies: [ui])
    ]
)
