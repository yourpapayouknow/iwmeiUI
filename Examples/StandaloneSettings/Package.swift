// swift-tools-version: 6.0
import PackageDescription

let ui: Target.Dependency = .product(name: "IwmeiUI", package: "iwmeiUI")

let package = Package(
    name: "StandaloneSettings",
    platforms: [.macOS(.v14)],
    dependencies: [.package(path: "../..")],
    targets: [
        .executableTarget(name: "StandaloneSettings", dependencies: [ui]),
        .testTarget(
            name: "StandaloneSettingsTests",
            dependencies: ["StandaloneSettings", ui],
            resources: [.copy("client-project.svg")]
        )
    ]
)
