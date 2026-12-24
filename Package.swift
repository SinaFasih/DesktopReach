// swift-tools-version: 5.10

import PackageDescription

let package = Package(
    name: "DesktopReach",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "DesktopReach", targets: ["DesktopReach"])
    ],
    targets: [
        .executableTarget(
            name: "DesktopReach",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("ApplicationServices"),
                .linkedFramework("Carbon"),
                .linkedFramework("ServiceManagement")
            ]
        )
    ]
)
