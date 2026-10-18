// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "CensorBeep",
    platforms: [.macOS(.v13)],
    products: [.executable(name: "CensorBeep", targets: ["CensorBeep"])],
    targets: [
        .target(name: "BeepCore"),
        .executableTarget(
            name: "CensorBeep",
            dependencies: ["BeepCore"],
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("Carbon"),
            ]
        ),
        .executableTarget(
            name: "BeepCoreChecks",
            dependencies: ["BeepCore"],
            path: "Tests/BeepCoreTests"
        ),
    ]
)
