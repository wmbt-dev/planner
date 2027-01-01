#if canImport(Sparkle)
import Foundation
import Sparkle

/// Tells the app that Sparkle is about to quit it for an update, see `AppUpdater.isRelaunching`.
internal final class UpdaterRelaunch: NSObject, SPUUpdaterDelegate {
    // Sparkle calls its delegate on the main thread.
    internal func updater(_: SPUUpdater, willInstallUpdate _: SUAppcastItem) {
        MainActor.assumeIsolated { AppUpdater.isRelaunching = true }
    }

    internal func updaterWillRelaunchApplication(_: SPUUpdater) {
        MainActor.assumeIsolated { AppUpdater.isRelaunching = true }
    }

    /// The install did not go through: the app stays, and Quit leaves it in the menu bar again.
    internal func updater(_: SPUUpdater, didAbortWithError _: any Error) {
        MainActor.assumeIsolated { AppUpdater.isRelaunching = false }
    }

    deinit {
        // Nothing to release; SwiftLint's required_deinit wants it stated.
    }
}
#endif
