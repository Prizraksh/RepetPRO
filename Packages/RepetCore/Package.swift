// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "RepetCore",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "RepetCore", targets: ["RepetCore"])],
    targets: [
        .target(name: "RepetCore"),
        .testTarget(name: "RepetCoreTests", dependencies: ["RepetCore"])
    ]
)
