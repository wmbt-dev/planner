import SwiftUI

/// Takes an entry dragged to the all-day row or the day headers: it becomes all-day on the day it is dropped on.
/// While it is over one, that day's column is tinted.
internal struct AllDayDrop: ViewModifier {
    /// The day under the pointer and where its column is in the view.
    internal struct Target: Equatable {
        internal let day: Date
        internal let minX: Double
        /// `nil` for the whole width.
        internal let width: CGFloat?
    }

    private static let radius = 8.0
    private static let fill = 0.15
    private static let inset = 1.0

    internal let model: DayModel
    /// What is under a point of the view, or `nil` where there is no day.
    internal let target: (CGPoint) -> Target?
    @State private var hovered: Target?

    internal func body(content: Content) -> some View {
        content
            .overlay(alignment: .leading) {
                if let hovered {
                    RoundedRectangle(cornerRadius: Self.radius)
                        .fill(.tint.opacity(Self.fill))
                        .strokeBorder(.tint)
                        .padding(Self.inset)
                        .frame(width: hovered.width)
                        .frame(maxWidth: hovered.width == nil ? .infinity : nil)
                        .offset(x: hovered.minX)
                        .allowsHitTesting(false)
                }
            }
            .dropDestination(for: String.self) { ids, session in
                hovered = nil
                if let id = ids.first, let dropped = target(session.location) {
                    model.moveToAllDay(id, on: dropped.day)
                }
            }
            .dropConfiguration { _ in
                DropConfiguration(operation: .move)
            }
            .onDropSessionUpdated { session in
                switch session.phase {
                case .active, .entering:
                    let over = target(session.location)
                    // The pointer moves far more often than the day under it changes.
                    if hovered != over {
                        hovered = over
                    }

                default:
                    hovered = nil
                }
            }
    }
}
