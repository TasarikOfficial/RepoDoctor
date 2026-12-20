// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "RepoDoctor",
    products: [
        .executable(name: "RepoDoctor", targets: ["RepoDoctor"]),
        .executable(name: "repodoctor", targets: ["RepoDoctorCLI"])
    ],
    targets: [
        .executableTarget(name: "RepoDoctor", path: "Sources/RepoDoctor"),
        .executableTarget(name: "RepoDoctorCLI", path: "Sources/RepoDoctorCLI")
    ]
)
