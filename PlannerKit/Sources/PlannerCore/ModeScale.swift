import Foundation

/// The arithmetic of the scale switcher: a ruler of evenly spaced ticks with a mark under each mode of
/// `ViewMode.zoomOrder`. A place is a fraction of the ruler's length: 0 at the first mode, 1 at the last.
public struct ModeScale: Sendable {
    /// How many ticks away from the marker a tick still stands taller.
    private static let reach = 3.0

    /// How many ticks one mode's mark is from the next.
    public let ticksPerMode: Int

    private var lastIndex: Int {
        ViewMode.zoomOrder.count - 1
    }

    /// The number of ticks, the marks included.
    public var tickCount: Int {
        lastIndex * ticksPerMode + 1
    }

    /// A scale with `ticksPerMode` ticks from one mode's mark to the next; at least one.
    public init(ticksPerMode: Int) {
        self.ticksPerMode = max(ticksPerMode, 1)
    }

    /// Where the mark of `mode` sits.
    public func place(of mode: ViewMode) -> Double {
        Double(ViewMode.zoomOrder.firstIndex(of: mode) ?? 0) / Double(lastIndex)
    }

    /// The place `offset` points from the first tick of a ruler `length` points long; stops at either end.
    public func place(atOffset offset: Double, length: Double) -> Double {
        let place = offset / length
        return place.isNaN ? 0 : min(max(place, 0), 1)
    }

    /// The mode whose mark is nearest to `place`.
    public func mode(at place: Double) -> ViewMode {
        let index = (self.place(atOffset: place, length: 1) * Double(lastIndex)).rounded()
        return ViewMode.zoomOrder[Int(index)]
    }

    /// Whether `tick`, counted from 0, is a mode's mark.
    public func isMark(tick: Int) -> Bool {
        tick.isMultiple(of: ticksPerMode)
    }

    /// How much taller `tick` stands beside a marker at `place`: 1 under the marker, 0 from `reach` ticks away.
    public func lift(ofTick tick: Int, markerAt place: Double) -> Double {
        let distance = abs(Double(tick) - place * Double(tickCount - 1))
        return max(0, 1 - distance / Self.reach)
    }
}
