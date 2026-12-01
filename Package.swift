// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "console",
    platforms: [
        .macOS(.v27),
        .iOS(.v27),
        .tvOS(.v27),
        .watchOS(.v27),
        .visionOS(.v27),
    ],
    products: [
        .library(
            name: "Console",
            targets: ["Console"]
        )
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/kernel", branch: "main", traits: ["KernelTerminal"]),
        .package(url: "https://github.com/rule-codes/ecma-48", branch: "main"),
        .package(
            url: "https://github.com/rule-codes/standard-library-extensions",
            branch: "main"
        ),
        .package(
            url: "https://github.com/rule-codes/byte",
            branch: "main"
        ),
        .package(url: "https://github.com/rule-codes/terminal", branch: "main", traits: ["Error", "Input"]),
    ],
    targets: [
        .target(
            name: "Console",
            dependencies: [

                .product(
                    name: "Kernel",
                    package: "kernel",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])
                ),
                .product(
                    name: "Kernel Terminal",
                    package: "kernel",
                    condition: .when(platforms: [.macOS, .iOS, .tvOS, .watchOS, .visionOS, .linux])
                ),
                .product(name: "ECMA 48", package: "ecma-48"),
                .product(
                    name: "Standard Library Extensions",
                    package: "standard-library-extensions"
                ),
                .product(name: "Terminal", package: "terminal"),
            ]
        ),
        .testTarget(
            name: "Console Tests",
            dependencies: [
                .target(name: "Console"),
                .product(name: "Byte", package: "byte"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    let ecosystem: [SwiftSetting] = [
        .strictMemorySafety(),
        .enableUpcomingFeature("ExistentialAny"),
        .enableUpcomingFeature("InternalImportsByDefault"),
        .enableUpcomingFeature("MemberImportVisibility"),
        .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
        .enableExperimentalFeature("Lifetimes"),
        .enableUpcomingFeature("InferIsolatedConformances"),
    ]

    let package: [SwiftSetting] = []

    target.swiftSettings = (target.swiftSettings ?? []) + ecosystem + package
}
