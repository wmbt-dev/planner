// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "PlannerKit",
    platforms: [.iOS(.v27), .macOS(.v27)],
    products: [
        .library(name: "PlannerCore", targets: ["PlannerCore"]),
        .library(name: "CalendarStore", targets: ["CalendarStore"]),
        .library(name: "WeatherStore", targets: ["WeatherStore"]),
        .library(name: "MapStore", targets: ["MapStore"]),
        .library(name: "PlannerUI", targets: ["PlannerUI"]),
        .library(name: "PlannerWidgets", targets: ["PlannerWidgets"]),
    ],
    targets: [
        .target(name: "PlannerCore"),
        .target(name: "CalendarStore", dependencies: ["PlannerCore"]),
        .target(name: "AIClient"),
        .target(name: "WeatherStore", dependencies: ["PlannerCore"]),
        .target(name: "MapStore", dependencies: ["PlannerCore"]),
        .target(name: "NotificationStore", dependencies: ["PlannerCore"]),
        .target(
            name: "PlannerUI",
            dependencies: ["PlannerCore", "CalendarStore", "AIClient", "WeatherStore", "MapStore", "NotificationStore"],
            // A link to the repository's CHANGELOG.md: the "What's New" page reads the one copy there is.
            resources: [.copy("CHANGELOG.md")]
        ),
        .target(name: "PlannerWidgets", dependencies: ["PlannerCore", "CalendarStore"]),
        .testTarget(name: "PlannerCoreTests", dependencies: ["PlannerCore"]),
        .testTarget(name: "AIClientTests", dependencies: ["AIClient"]),
        .testTarget(name: "CalendarStoreTests", dependencies: ["CalendarStore", "PlannerCore"]),
    ],
    swiftLanguageModes: [.v6]
)
