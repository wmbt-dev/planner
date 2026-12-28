import PlannerCore
import SwiftUI

/// A small wombat, pixel or line, that moves while something is being worked out, the way the user picked.
internal struct WombatThinking: View {
    /// Where the side the wombat looks to is kept in the defaults.
    internal static let looksLeftKey = "wombatThoughtLooksLeft"
    private static let beat = 0.12
    /// The shimmer: how long the band takes to cross, half its width in cells, and how faint it is.
    private static let crossing = 1.2
    private static let band = 1.5
    internal static let faint = 0.35

    @AppStorage(WombatThought.defaultsKey)
    private var thought = WombatThought.earTwitch
    @AppStorage(WombatStyle.defaultsKey)
    private var style = WombatStyle.pixel
    /// Left is towards the field it thinks for, which it sits after.
    @AppStorage(Self.looksLeftKey)
    private var looksLeft = true
    @ScaledMetric(relativeTo: .callout)
    private var height = 22.0

    internal var body: some View {
        TimelineView(.animation(minimumInterval: Self.beat)) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            let step = Int(time / Self.beat)
            let columns = thought == .shimmer ? (sweep(at: time) - Self.band)...(sweep(at: time) + Self.band) : nil
            switch style {
            case .line:
                WombatLine(frame: thought.lineFrame(at: step), band: columns, side: height, isMirrored: looksLeft)

            case .pixel:
                ZStack {
                    WombatCells(frame: thought.frame(at: step), band: columns, isUnderBand: false)
                    WombatCells(frame: thought.frame(at: step), band: columns, isUnderBand: true)
                        .opacity(Self.faint)
                }
            }
        }
        .frame(width: height, height: height)
        .scaleEffect(x: looksLeft ? -1 : 1)
        .foregroundStyle(.secondary)
        .accessibilityElement()
        .accessibilityLabel("Reading")
    }

    /// The column of the band, which starts before the first column and ends after the last.
    private func sweep(at time: Double) -> Double {
        let crossed = (time / Self.crossing).truncatingRemainder(dividingBy: 1)
        return crossed * (Double(WombatThought.side) + Self.band + Self.band) - Self.band
    }
}

#Preview {
    WombatThinking()
}
