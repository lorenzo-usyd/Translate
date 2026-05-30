// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "Translate",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "Translate", targets: ["Translate"])
    ],
    targets: [
        .executableTarget(
            name: "Translate",
            linkerSettings: [
                .linkedFramework("AppKit"),
                .linkedFramework("ApplicationServices"),
                .linkedFramework("Carbon"),
                .linkedFramework("Security"),
                .linkedFramework("SwiftUI")
            ]
        )
    ]
)
