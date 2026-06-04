// swift-tools-version: 6.2
//
//  Package.swift
//  TOMLCodec
//
//  Created by Biao Luo on 31/05/2026.
//

import PackageDescription

let package = Package(
    name: "TOMLCodec",
    products: [
        .library(
            name: "TOMLCodec",
            targets: ["TOMLCodec"]
        )
    ],
    targets: [
        .target(
            name: "TOMLCodec"
        ),
        .testTarget(
            name: "TOMLCodecTests",
            dependencies: ["TOMLCodec"],
            resources: [
                .copy("Fixtures")
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)
