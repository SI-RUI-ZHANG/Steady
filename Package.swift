// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Steady",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "Steady", targets: ["Steady"]),
        .library(name: "SteadyMenu", targets: ["SteadyMenu"])
    ],
    targets: [
        .executableTarget(name: "Steady", dependencies: ["SteadyMenu"]),
        .target(name: "SteadyMenu"),
        .executableTarget(name: "MenuChecks", dependencies: ["SteadyMenu"],
                          path: "Tests/SteadyMenuTests")
    ]
)
