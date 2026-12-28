import PlannerCore
import SwiftUI

/// The drawing of the scale switcher: the ticks, the marker and, during a drag, the mode's name above it.
/// The marker's place animates, so the marker slides and the ticks beside it rise as it passes.
internal struct ModeScaleMarks: View, @MainActor Animatable {
    /// Room either side of the ruler, so the marker is not cut.
    internal static let inset = 8.0
    private static let fineHeight = 6.0
    private static let markHeight = 9.0
    private static let liftHeight = 4.0
    private static let markerHeight = 15.0
    private static let tickWidth = 1.0
    private static let markerWidth = 2.5
    private static let letterGap = 1.0
    private static let half = 0.5

    internal let scale: ModeScale
    /// The points from one tick to the next.
    internal let spacing: Double
    /// Where the marker is, as a place on `scale`.
    internal var marker: Double
    /// The name above the marker; `nil` leaves the room empty.
    internal let label: String?

    @ScaledMetric(relativeTo: .caption2)
    private var letterHeight = 12.0

    internal var animatableData: Double {
        get { marker }
        set { marker = newValue }
    }

    /// The length of the ruler, from the first tick to the last.
    internal var length: Double {
        spacing * Double(scale.tickCount - 1)
    }

    internal var body: some View {
        Canvas { context, size in
            for tick in 0..<scale.tickCount {
                let height = (scale.isMark(tick: tick) ? Self.markHeight : Self.fineHeight)
                    + Self.liftHeight * scale.lift(ofTick: tick, markerAt: marker)
                context.fill(
                    bar(at: Double(tick) * spacing, width: Self.tickWidth, height: height),
                    with: .style(.tertiary)
                )
            }
            if let label {
                let name = context.resolve(Text(label).font(.caption2.weight(.semibold)).foregroundStyle(.primary))
                let reach = name.measure(in: size).width * Self.half
                // Over the marker, but whole at either end of the ruler.
                let middle = min(max(Self.inset + marker * length, reach), size.width - reach)
                context.draw(name, at: CGPoint(x: middle, y: letterHeight), anchor: .bottom)
            }
            context.fill(
                bar(at: marker * length, width: Self.markerWidth, height: Self.markerHeight),
                with: .style(.tint)
            )
        }
        .frame(width: Self.inset + length + Self.inset, height: Self.markerHeight + Self.letterGap + letterHeight)
    }

    /// An upright bar standing on the ruler's base line, centred `offset` points from the first tick.
    private func bar(at offset: Double, width: Double, height: Double) -> Path {
        let rect = CGRect(
            x: Self.inset + offset - width * Self.half,
            y: letterHeight + Self.letterGap + Self.markerHeight - height,
            width: width,
            height: height
        )
        return Path(roundedRect: rect, cornerRadius: width * Self.half)
    }
}
