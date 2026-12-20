// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "IgnavItineraries",
  platforms: [.iOS(.v15), .macOS(.v12), .watchOS(.v8), .tvOS(.v15)],
  products: [
    .library(name: "IgnavItineraries", targets: ["IgnavItineraries"])
  ],
  targets: [
    .target(name: "IgnavItineraries"),
    .testTarget(
      name: "IgnavItinerariesTests",
      dependencies: ["IgnavItineraries"],
      resources: [.copy("Fixtures")]
    ),
  ]
)
