// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "XiaoBaiFred",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "XiaoBaiFred", targets: ["XiaoBaiFred"])
    ],
    dependencies: [
        .package(url: "https://github.com/groue/GRDB.swift.git", from: "6.24.0")
    ],
    targets: [
        .executableTarget(
            name: "XiaoBaiFred",
            dependencies: [
                .product(name: "GRDB", package: "GRDB.swift")
            ],
            path: "XiaoBaiFred",
            exclude: ["Info.plist"],
            resources: [
                .copy("Resources")
            ]
        )
    ]
)
