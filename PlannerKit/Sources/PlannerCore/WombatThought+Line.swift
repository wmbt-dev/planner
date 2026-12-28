import Foundation

extension WombatThought {
    // The parts of the line drawings, from design/wombat-thinking-line.html.
    private static let body = """
        M 28,90 C 16,74 18,50 44,42 C 62,36 80,40 90,50 C 100,54 107,62 105,69
        C 104,76 97,79 90,79 L 88,90 L 76,90 L 75,82 L 48,82 L 47,90 Z
        """
    private static let bodyForeUp = """
        M 28,90 C 16,74 18,50 44,42 C 62,36 80,40 90,50 C 100,54 107,62 105,69
        C 104,76 97,79 90,79 L 89.27,83 L 75.13,83 L 75,82 L 48,82 L 47,90 Z
        """
    private static let bodyHindUp = """
        M 23.45,83 C 16,74 18,50 44,42 C 62,36 80,40 90,50 C 100,54 107,62 105,69
        C 104,76 97,79 90,79 L 88,90 L 76,90 L 75,82 L 48,82 L 47.88,83 Z
        """
    private static let ear = """
        M 78,47 Q 80,37 89,44
        """
    private static let earUp = """
        M 77,47 Q 77,29 89,43
        """
    private static let lid = """
        M 88,61 Q 92,64 96,61
        """
    private static let eye = """
        M 95,61 C 95,62.66 93.66,64 92,64 C 90.34,64 89,62.66 89,61 C 89,59.34 90.34,58 92,58
        C 93.66,58 95,59.34 95,61 Z
        """
    private static let eyeBack = """
        M 91.5,61 C 91.5,62.66 90.16,64 88.5,64 C 86.84,64 85.5,62.66 85.5,61
        C 85.5,59.34 86.84,58 88.5,58 C 90.16,58 91.5,59.34 91.5,61 Z
        """
    private static let eyeAhead = """
        M 98.5,61 C 98.5,62.66 97.16,64 95.5,64 C 93.84,64 92.5,62.66 92.5,61
        C 92.5,59.34 93.84,58 95.5,58 C 97.16,58 98.5,59.34 98.5,61 Z
        """
    private static let dot1 = """
        M 87.2,26 C 87.2,27.77 85.77,29.2 84,29.2 C 82.23,29.2 80.8,27.77 80.8,26
        C 80.8,24.23 82.23,22.8 84,22.8 C 85.77,22.8 87.2,24.23 87.2,26 Z
        """
    private static let dot2 = """
        M 98.2,26 C 98.2,27.77 96.77,29.2 95,29.2 C 93.23,29.2 91.8,27.77 91.8,26
        C 91.8,24.23 93.23,22.8 95,22.8 C 96.77,22.8 98.2,24.23 98.2,26 Z
        """
    private static let dot3 = """
        M 109.2,26 C 109.2,27.77 107.77,29.2 106,29.2 C 104.23,29.2 102.8,27.77 102.8,26
        C 102.8,24.23 104.23,22.8 106,22.8 C 107.77,22.8 109.2,24.23 109.2,26 Z
        """
    private static let markDot = """
        M 104.8,34 C 104.8,35.55 103.55,36.8 102,36.8 C 100.45,36.8 99.2,35.55 99.2,34
        C 99.2,32.45 100.45,31.2 102,31.2 C 103.55,31.2 104.8,32.45 104.8,34 Z
        """
    private static let mark1 = """
        M 102,27 Q 102,22.5 105,20.5 C 105.92,20.02 106.71,19.33 107.31,18.49
        """
    private static let mark2 = """
        M 102,27 Q 102,22.5 105,20.5 C 107.35,19.28 108.73,16.75 108.47,14.11
        C 108.21,11.47 106.38,9.25 103.84,8.5
        """
    private static let mark3 = """
        M 102,27 Q 102,22.5 105,20.5 C 107.86,19.01 109.2,15.66 108.14,12.61
        C 107.09,9.56 103.96,7.75 100.79,8.35 C 97.63,8.95 95.38,11.78 95.51,15
        """
    private static let starBig = """
        M 101,12.9 Q 101,22 110.1,22 Q 101,22 101,31.1 Q 101,22 91.9,22 Q 101,22 101,12.9 Z
        """
    private static let starsSmall = """
        M 91,6.75 Q 91,12 96.25,12 Q 91,12 91,17.25 Q 91,12 85.75,12 Q 91,12 91,6.75 Z
        M 105.5,22.75 Q 105.5,28 110.75,28 Q 105.5,28 105.5,33.25 Q 105.5,28 100.25,28
        Q 105.5,28 105.5,22.75 Z
        """

    /// The drawings of the movement in the line style, one for each of `frames`.
    public var lineFrames: [WombatLineFrame] {
        switch self {
        case .blink:
            // The lid of the shut eye is a line, so it goes with the outlines.
            [Self.drawing(), Self.drawing(ear: Self.ear + " " + Self.lid, eye: "")]

        case .dots:
            [
                "",
                Self.dot1,
                [Self.dot1, Self.dot2].joined(separator: " "),
                [Self.dot1, Self.dot2, Self.dot3].joined(separator: " "),
            ]
            .map { Self.drawing(over: $0) }

        case .earTwitch:
            [Self.drawing(), Self.drawing(ear: Self.earUp)]

        case .eyeReads:
            [Self.eye, Self.eyeBack, Self.eyeAhead].map { Self.drawing(eye: $0) }

        case .questionMark:
            [Self.drawing(), Self.drawing(over: Self.markDot)]
                + [Self.mark1, Self.mark2, Self.mark3].map { Self.drawing(mark: $0, over: Self.markDot) }

        case .shimmer:
            [Self.drawing()]

        case .sparkles:
            [Self.starBig, Self.starsSmall].map { Self.drawing(over: $0) }

        case .walk:
            [Self.bodyForeUp, Self.bodyHindUp].map { Self.drawing(body: $0) }
        }
    }

    /// A drawing of the usual wombat with the given parts in place of its own, a question mark and shapes over it.
    private static func drawing(
        body: String = body,
        ear: String = ear,
        eye: String = eye,
        mark: String = "",
        over: String = ""
    ) -> WombatLineFrame {
        WombatLineFrame(
            strokes: [body, ear].joined(separator: " "),
            thin: mark,
            fills: [eye, over].joined(separator: " ")
        )
    }

    /// The line drawing at `beat`, counted from any start; the rounds repeat.
    public func lineFrame(at beat: Int) -> WombatLineFrame {
        lineFrames[frameIndex(at: beat)]
    }
}
