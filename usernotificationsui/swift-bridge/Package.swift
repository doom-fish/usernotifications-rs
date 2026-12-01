// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "UserNotificationsUIBridge",
    platforms: [
        .macOS(.v12)
    ],
    products: [
        .library(
            name: "UserNotificationsUIBridge",
            type: .static,
            targets: ["UserNotificationsUIBridge"]
        )
    ],
    targets: [
        .target(
            name: "UserNotificationsUIABI",
            path: "Sources/UserNotificationsUIABI",
            publicHeadersPath: "include"
        ),
        .target(
            name: "UserNotificationsUIBridge",
            dependencies: ["UserNotificationsUIABI"],
            path: "Sources/UserNotificationsUIBridge"
        )
    ]
)
