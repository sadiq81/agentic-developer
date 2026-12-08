// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "FoundationKit",
    
    platforms: [
        .iOS(.v17),
    ],
    
    products: [
        .library(name: "Configuration", targets: ["Configuration"]),
        .library(name: "Theme", targets: ["Theme"]),
        .library(name: "Storage", targets: ["Storage"]),
        .library(name: "Networking", targets: ["Networking"]),
        .library(name: "OAuth", targets: ["OAuth"]),
        .library(name: "Coordinator", targets: ["Coordinator"]),
    ],
    
    dependencies: [
        .package(url: "https://github.com/hmlongco/Factory", exact: "3.6.1"),
    ],
    
    targets: [
        .target(
            name: "Configuration",
            dependencies: [.product(name: "FactoryKit", package: "Factory")]
        ),
        .target(name: "Theme", exclude: ["swiftgen.yml"], resources: [.process("Resources")]),
        .target(name: "Storage", resources: [.copy("PrivacyInfo.xcprivacy")]),
        .target(
            name: "Networking",
            dependencies: [.product(name: "FactoryKit", package: "Factory")]
        ),
        .target(
            name: "OAuth",
            dependencies: [
                "Networking",
                "Storage",
                "Configuration",
                .product(name: "FactoryKit", package: "Factory"),
            ]
        ),
        .target(name: "Coordinator"),
        // MARK: Test
        .testTarget(
            name: "ConfigurationTests",
            dependencies: ["Configuration"]
        ),
        .testTarget(name: "StorageTests", dependencies: ["Storage"]),
        .testTarget(
            name: "NetworkingTests",
            dependencies: [
                "Networking",
                .product(name: "FactoryKit", package: "Factory"),
            ]
        ),
        .testTarget(
            name: "OAuthTests",
            dependencies: [
                "OAuth",
                .product(name: "FactoryKit", package: "Factory"),
            ]
        ),
    ]
)
