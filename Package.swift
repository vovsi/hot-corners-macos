// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Xangle",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "Xangle",
            path: "Sources/Xangle"
        )
    ]
)
