import SwiftUI

/// A scene that also refreshes `model`, its notifications and the widgets when the system wakes the app in the
/// background. Only the iPhone and iPad are woken; the Mac app keeps running.
public struct RefreshedInBackground<Content: Scene>: Scene {
    private let model: DayModel
    private let content: Content

    public var body: some Scene {
        #if os(iOS)
        content.backgroundTask(.appRefresh(BackgroundRefresh.taskID)) { [model] in await BackgroundRefresh.run(model) }
        #else
        content
        #endif
    }

    /// Wraps `content`, the scene of the app that shows `model`.
    public init(model: DayModel, @SceneBuilder content: () -> Content) {
        self.model = model
        self.content = content()
    }
}
