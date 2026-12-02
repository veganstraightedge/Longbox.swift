// swift-tools-version: 6.4
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
  name: "Longbox",
  platforms: [
    .macOS(.v27),
    .iOS(.v27),
  ],
  products: [
    // Products define the executables and libraries a package produces, making them visible to other packages.
    .library(
      name: "LongboxKit",
      targets: ["LongboxKit"]
    ),
    .executable(
      name: "longbox",
      targets: ["LongboxCLI"]
    ),
  ],
  dependencies: [
    .package(url: "https://github.com/veganstraightedge/ComicInfo.swift.git", from: "1.13.0"),
    .package(url: "https://github.com/veganstraightedge/ComicBook.swift.git", from: "0.9.2"),
    .package(url: "https://github.com/jpsim/Yams.git", from: "6.3.0"),
    .package(url: "https://github.com/tadija/AEXML.git", from: "4.7.4"),
    .package(url: "https://github.com/apple/swift-argument-parser.git", from: "1.8.2"),
  ],
  targets: [
    // Targets are the basic building blocks of a package, defining a module or a test suite.
    // Targets can depend on other targets in this package and products from dependencies.
    .target(
      name: "LongboxKit",
      dependencies: [
        .product(name: "AEXML", package: "AEXML"),
        .product(name: "ComicBook", package: "ComicBook.swift"),
        .product(name: "ComicInfo", package: "ComicInfo.swift"),
        .product(name: "Yams", package: "Yams"),
      ]
    ),
    .executableTarget(
      name: "LongboxCLI",
      dependencies: [
        "LongboxKit",
        .product(name: "ArgumentParser", package: "swift-argument-parser"),
      ]
    ),
    .testTarget(
      name: "LongboxKitTests",
      dependencies: [
        "LongboxKit",
        .product(name: "ComicBook", package: "ComicBook.swift"),
        .product(name: "ComicInfo", package: "ComicInfo.swift"),
        .product(name: "Yams", package: "Yams"),
      ],
      resources: [.copy("Fixtures")]
    ),
  ]
)
