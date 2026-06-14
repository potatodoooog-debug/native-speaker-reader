// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "NativeSpeakerReader",
    platforms: [
        .macOS(.v14),
        .iOS(.v17)
    ],
    products: [
        .library(name: "NativeSpeakerCore", targets: ["NativeSpeakerCore"]),
        .executable(name: "NativeSpeakerApp", targets: ["NativeSpeakerApp"]),
        .executable(name: "NativeSpeakerCoreChecks", targets: ["NativeSpeakerCoreChecks"]),
        .executable(name: "NativeSpeakerExplainQualityChecks", targets: ["NativeSpeakerExplainQualityChecks"]),
        .executable(name: "NativeSpeakerAIValidation", targets: ["NativeSpeakerAIValidation"]),
        .executable(name: "NativeSpeakerSmokeTests", targets: ["NativeSpeakerSmokeTests"]),
        .executable(name: "NativeSpeakerPDFRegression", targets: ["NativeSpeakerPDFRegression"])
    ],
    targets: [
        .target(
            name: "NativeSpeakerCore",
            swiftSettings: [
                .enableUpcomingFeature("ExistentialAny")
            ]
        ),
        .executableTarget(
            name: "NativeSpeakerApp",
            dependencies: ["NativeSpeakerCore"],
            swiftSettings: [
                .enableUpcomingFeature("ExistentialAny")
            ]
        ),
        .executableTarget(
            name: "NativeSpeakerCoreChecks",
            dependencies: ["NativeSpeakerCore"]
        ),
        .executableTarget(
            name: "NativeSpeakerExplainQualityChecks",
            dependencies: ["NativeSpeakerCore"]
        ),
        .executableTarget(
            name: "NativeSpeakerAIValidation",
            dependencies: ["NativeSpeakerCore"]
        ),
        .executableTarget(
            name: "NativeSpeakerSmokeTests",
            dependencies: ["NativeSpeakerCore"],
            swiftSettings: [
                .enableUpcomingFeature("ExistentialAny")
            ]
        ),
        .executableTarget(
            name: "NativeSpeakerPDFRegression",
            dependencies: ["NativeSpeakerCore"]
        )
    ]
)
