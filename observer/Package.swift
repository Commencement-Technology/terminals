// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "TerminalObserver",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "TerminalObserver", targets: ["TerminalObserver"])
    ],
    targets: [
        .executableTarget(
            name: "TerminalObserver",
            path: "TerminalObserver"
        )
    ]
)
