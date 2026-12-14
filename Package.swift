// swift-tools-version: 5.8
import PackageDescription

let package = Package(
    name: "BreezeMac",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "BreezeMac", targets: ["BreezeMac"]),
        .executable(name: "breezemac-helper", targets: ["BreezeHelper"])
    ],
    targets: [
        .target(
            name: "CSMC",
            path: "Sources/CSMC",
            publicHeadersPath: "include",
            linkerSettings: [
                .linkedFramework("IOKit"),
                .linkedFramework("CoreFoundation")
            ]
        ),
        .target(
            name: "BreezeCore",
            dependencies: ["CSMC"],
            path: "Sources/BreezeCore"
        ),
        .executableTarget(
            name: "BreezeHelper",
            dependencies: ["BreezeCore"],
            path: "Sources/BreezeHelper"
        ),
        .executableTarget(
            name: "BreezeMac",
            dependencies: ["BreezeCore"],
            path: "Sources/BreezeMac",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("SwiftUI")
            ]
        )
    ]
)
