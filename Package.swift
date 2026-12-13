// swift-tools-version: 6.0
// 定义框架与两个独立的展示程序
import PackageDescription
let package = Package(name: "IwmeiUI", platforms: [.macOS(.v14)], products: [
    .library(name: "IwmeiUI", targets: ["IwmeiUI"]),
    .library(name: "IwmeiUISwiftUI", targets: ["IwmeiUISwiftUI"])
], targets: [
    .target(name: "Head", resources: [.process("Icons")]),
    .target(name: "IwmeiUI", dependencies: ["Head"]),
    .target(name: "IwmeiUISwiftUI", dependencies: ["IwmeiUI"]),
    .target(name: "Scene", dependencies: ["Head"]),
    .target(name: "Gallery", dependencies: ["IwmeiUI", "Scene"]),
    .target(name: "Base", dependencies: ["Scene"]),
    .executableTarget(name: "demo", dependencies: ["Gallery"], path: "cli/demo"),
    .executableTarget(name: "baseline", dependencies: ["Base"], path: "cli/baseline"),
    .testTarget(name: "UITests", dependencies: ["IwmeiUI", "Gallery", "Scene"], path: "tests", exclude: ["bench.zsh", "summary.zsh", "elements", "host"])
])
