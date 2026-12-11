// swift-tools-version: 5.9

import PackageDescription

let package = Package(
    name: "alternate_app_icon",
    platforms: [
        .iOS("15.0")
    ],
    products: [
        .library(name: "alternate-app-icon", targets: ["alternate_app_icon"])
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework")
    ],
    targets: [
        .target(
            name: "alternate_app_icon",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework")
            ],
            resources: [
                .process("PrivacyInfo.xcprivacy")
            ]
        )
    ]
)
