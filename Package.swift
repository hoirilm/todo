// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TodoNotch",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "TodoNotch", targets: ["TodoNotch"])
    ],
    targets: [
        .executableTarget(
            name: "TodoNotch",
            path: "Sources/TodoNotch"
        )
    ]
)
