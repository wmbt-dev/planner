#if canImport(UIKit)
import UIKit
#endif

/// What the app runs on, where the size class is not enough to tell.
internal enum Device {
    /// An iPhone: it has no keyboard for shortcuts, and little room for buttons.
    @MainActor internal static var isPhone: Bool {
        #if canImport(UIKit)
        UIDevice.current.userInterfaceIdiom == .phone
        #else
        false
        #endif
    }
}
