import Foundation

/// One drawing of the thinking wombat in the line style: paths in a square of `side` units.
/// A path is steps set apart by spaces: a letter (M move, L line, Q and C curves, Z close), then its points as "x,y".
public struct WombatLineFrame: Sendable, Equatable {
    /// A step of a path: its letter and its points, the point it ends at last.
    public struct Step: Sendable {
        /// The letter of the step.
        public let command: Character
        /// The control points, then the end point; none for a close.
        public let points: [CGPoint]
    }

    /// The left edge of the square the paths are drawn in.
    public static let left = 15.0
    /// The top edge of the square.
    public static let top = -2.0
    /// The side of the square.
    public static let side = 96.0
    /// How wide the line is.
    public static let weight = 5.0
    /// How wide the thinner line of the question mark is.
    public static let thinWeight = 3.75
    /// The middle of the question mark, which it is turned about so that it reads when the wombat looks left.
    public static let markMiddle = 102.0

    /// The outlines, drawn `weight` wide.
    public let strokes: String
    /// The stroke of the question mark, drawn `thinWeight` wide.
    public let thin: String
    /// The filled shapes: the eye, dots and stars.
    public let fills: String

    /// The steps of `path`. A word that is neither a letter nor a point is left out.
    public static func steps(of path: String) -> [Step] {
        var steps: [(command: Character, points: [CGPoint])] = []
        for word in path.split(whereSeparator: \.isWhitespace) {
            let pair = word.split(separator: ",").compactMap { Double($0) }
            if let horizontal = pair.first, let vertical = pair.last, pair.count > 1, let last = steps.indices.last {
                steps[last].points.append(CGPoint(x: horizontal, y: vertical))
            } else if let command = word.first, command.isLetter, word.count == 1 {
                steps.append((command, []))
            }
        }
        return steps.map { Step(command: $0.command, points: $0.points) }
    }
}
