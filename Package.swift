// swift-tools-version: 5.9
import PackageDescription

let package = Package(
  name: "CloudflareCostMonitor", platforms: [.macOS(.v13)],
  products: [.executable(name: "CloudflareCostMonitor", targets: ["MonitorApp"])],
  targets: [
    .target(name: "MonitorCore"),
    .executableTarget(name: "MonitorApp", dependencies: ["MonitorCore"]),
    .testTarget(name: "MonitorCoreTests", dependencies: ["MonitorCore"]),
  ])
