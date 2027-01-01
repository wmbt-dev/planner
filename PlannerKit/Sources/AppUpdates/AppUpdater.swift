import Foundation
import PlannerCore
#if canImport(Sparkle)
import Sparkle
#endif

/// The Mac app's own updater, for the build that is downloaded outside the App Store.
///
/// Sparkle is linked only when the package is built with `PLANNER_SELF_UPDATING=1`, which `scripts/package.sh`
/// sets. In every other build, and on iPhone and iPad, there is no updater and `shared` is nil.
@MainActor
@preconcurrency
public final class AppUpdater {
    /// The updater of this build, started on first use; nil in a build that does not update itself.
    public static let shared = AppUpdater()

    /// The updater is quitting the app to install a version: the app must not stay in the menu bar instead.
    public internal(set) static var isRelaunching = false

    #if canImport(Sparkle)
    private let controller: SPUStandardUpdaterController
    /// Sparkle keeps its delegate weakly.
    private let relaunch = UpdaterRelaunch()

    /// Whether the app looks for a new version by itself. Sparkle keeps the choice.
    public var checksAutomatically: Bool {
        get { controller.updater.automaticallyChecksForUpdates }
        set { controller.updater.automaticallyChecksForUpdates = newValue }
    }
    #else
    /// Whether the app looks for a new version by itself. Never, in a build with no updater.
    public var checksAutomatically: Bool {
        get { false }
        set { _ = newValue }
    }
    #endif

    private init?() {
        #if canImport(Sparkle)
        // A build without a feed address, such as one run from Xcode, has nothing to check.
        let feed = Bundle.main.object(forInfoDictionaryKey: UpdateFeed.infoKey) as? String
        guard UpdateFeed.url(feed) != nil else {
            return nil
        }
        controller = SPUStandardUpdaterController(
            startingUpdater: true,
            updaterDelegate: relaunch,
            userDriverDelegate: nil
        )
        #else
        return nil
        #endif
    }

    /// Looks for a new version now and shows the result, as Check for Updates… does.
    public func check() {
        #if canImport(Sparkle)
        controller.checkForUpdates(nil)
        #endif
    }

    deinit {
        // Nothing to release; SwiftLint's required_deinit wants it stated.
    }
}
