// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "RepoDoctor",
    platforms: [.macOS(.v14)],
    products: [.executable(name: "RepoDoctor", targets: ["RepoDoctor"])],
    targets: [.executableTarget(name: "RepoDoctor", path: "Sources/RepoDoctor")]
)
