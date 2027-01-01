#if os(macOS)
import PlannerCore
import SwiftUI

/// The small wombat standing still, for the menu bar: drawn in the style, with the first frame of the movement
/// and looking the way the user picked under Appearance.
internal struct MenuBarWombat: View {
    /// The height of an icon in the menu bar, in points.
    private static let side = 18.0
    /// Pixels for a point: enough for any display, and a template image is scaled down cleanly.
    private static let scale = 2.0

    internal let style: WombatStyle
    internal let thought: WombatThought
    internal let looksLeft: Bool

    /// The drawing as a template image, which the menu bar tints for light and dark.
    @MainActor internal var icon: NSImage? {
        let renderer = ImageRenderer(content: self)
        renderer.scale = Self.scale
        let image = renderer.nsImage
        image?.isTemplate = true
        return image
    }

    internal var body: some View {
        Group {
            switch style {
            case .line:
                WombatLine(frame: thought.lineFrame(at: 0), band: nil, side: Self.side, isMirrored: looksLeft)

            case .pixel:
                WombatCells(frame: thought.frame(at: 0), band: nil, isUnderBand: false)
            }
        }
        .frame(width: Self.side, height: Self.side)
        .scaleEffect(x: looksLeft ? -1 : 1)
    }
}
#endif
