import Foundation
import PlannerCore

extension ExtraTimeZone {
    /// Where the id of the zone the timeline shows is kept in the defaults.
    internal static let pickedKey = "shownTimeZone"

    /// The extra zones this device shows, in the user's order. An iPhone has room for the first one only.
    @MainActor
    internal static func shown(data: Data) -> [Self] {
        let all = list(data: data)
        return Device.isPhone ? Array(all.prefix(1)) : all
    }

    /// The one zone the timeline shows at its right: the one with the id `picked`, or else the first.
    internal static func timeline(data: Data, picked: String) -> Self? {
        let all = list(data: data)
        return all.first { $0.id == picked } ?? all.first
    }

    /// The time of day in this zone at `instant`, in the user's 12 or 24 hour style. Without `minutes` only the
    /// hour, for the hour lines of a zone whole hours away.
    internal func time(at instant: Date, minutes: Bool) -> String {
        let style = Date.FormatStyle(timeZone: zone)
        return instant.formatted(minutes ? style.hour().minute() : style.hour())
    }
}
