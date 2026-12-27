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
        .package(url: "https://github.com/rule-codes/kernel", branch: "main", traits: ["Terminal"]),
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
        .package(url: "https://github.com/rule-codes/iso-9899", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/unicode-ucd", branch: "main"),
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
                .product(name: "Terminal Error", package: "terminal"),
                .product(name: "ISO 9899", package: "iso-9899"),
                .product(name: "Byte", package: "byte"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Unicode UCD", package: "unicode-ucd"),
                .target(name: "Console Shims"),
            ]
        ),
        .target(
            name: "Console Shims",
            dependencies: [],
            publicHeadersPath: "include"
        ),
        .testTarget(
            name: "Console Tests",
            dependencies: [
                .target(name: "Console"),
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
                .product(name: "Byte", package: "byte"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}
