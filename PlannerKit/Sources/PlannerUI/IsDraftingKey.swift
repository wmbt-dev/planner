import SwiftUI

/// Whether a new event is being typed on the timeline grid, for the views around it that make room.
internal enum IsDraftingKey: PreferenceKey {
    internal static let defaultValue = false

    internal static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}
