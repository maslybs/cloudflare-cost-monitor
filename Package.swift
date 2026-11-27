// swift-tools-version: 5.9
import PackageDescription

let package = Package(
  name: "OneAICostMonitor", platforms: [.macOS(.v13)],
  products: [.executable(name: "OneAICostMonitor", targets: ["MonitorApp"])],
  targets: [
    .target(name: "MonitorCore"),
    .executableTarget(name: "MonitorApp", dependencies: ["MonitorCore"]),
    .testTarget(name: "MonitorCoreTests", dependencies: ["MonitorCore"]),
  ])
