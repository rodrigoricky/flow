// swift-tools-version: 6.2
import PackageDescription
#if os(macOS)
let package = Package(name: "Flow", platforms: [.macOS("26.0")], products: [.executable(name: "Flow", targets: ["Flow"])], targets: [.target(name: "FlowCore"), .executableTarget(name: "Flow", dependencies: ["FlowCore"]), .testTarget(name: "FlowCoreTests", dependencies: ["FlowCore"])])

#else
let package = Package(name: "Flow", products: [.library(name: "FlowCore", targets: ["FlowCore"])], targets: [.target(name: "FlowCore"), .testTarget(name: "FlowCoreTests", dependencies: ["FlowCore"])])
#endif
