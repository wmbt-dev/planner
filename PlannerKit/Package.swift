// swift-tools-version: 6.4
import PackageDescription

// Sparkle is linked only into the Mac build made for direct download, which scripts/package.sh builds with
// this variable set. Every other build has no updater in it, as TestFlight requires. See docs/updates.md.
let isSelfUpdating = Context.environment["PLANNER_SELF_UPDATING"] == "1"
let sparkle: [Target.Dependency] = isSelfUpdating
    ? [.product(name: "Sparkle", package: "Sparkle", condition: .when(platforms: [.macOS]))]
    : []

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
    dependencies: isSelfUpdating
        // Sparkle 2.11.1, pinned by commit: no Package.resolved is kept for a dependency most builds lack.
        ? [.package(url: "https://github.com/sparkle-project/Sparkle", revision: "7653e0fd5fedeac1951de8059ca891396f8b808c")]
        : [],
    targets: [
        .target(name: "PlannerCore"),
        .target(name: "CalendarStore", dependencies: ["PlannerCore"]),
        .target(name: "AIClient"),
        .target(name: "WeatherStore", dependencies: ["PlannerCore"]),
        .target(name: "MapStore", dependencies: ["PlannerCore"]),
        .target(name: "NotificationStore", dependencies: ["PlannerCore"]),
        .target(name: "AppUpdates", dependencies: ["PlannerCore"] + sparkle),
        .target(
            name: "PlannerUI",
            dependencies: ["PlannerCore", "CalendarStore", "AIClient", "WeatherStore", "MapStore", "NotificationStore",
                           "AppUpdates"],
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
