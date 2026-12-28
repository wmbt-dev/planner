import Foundation

/// How the small wombat moves while it thinks; the user picks one in the settings.
public enum WombatThought: String, Sendable, CaseIterable, Identifiable {
    case blink = "blink"
    case dots = "dots"
    case earTwitch = "ear_twitch"
    case eyeReads = "eye_reads"
    case questionMark = "question_mark"
    case shimmer = "shimmer"
    case sparkles = "sparkles"
    case walk = "walk"

    /// Where the user's pick is kept in the defaults.
    public static let defaultsKey = "wombatThought"
    /// How many cells a frame has each way.
    public static let side = 15

    // The upper rows of a frame: what appears over the wombat.
    private static let bare = """
        ...............
        ...............
        ...............
        ...............
        ...............
        """
    private static let dot1 = """
        ...............
        ...............
        ...............
        ..........#....
        ...............
        """
    private static let dot2 = """
        ...............
        ...............
        ...............
        ..........#.#..
        ...............
        """
    private static let dot3 = """
        ...............
        ...............
        ...............
        ..........#.#.#
        ...............
        """
    private static let ask1 = """
        ...............
        ...............
        ...............
        ...............
        .............#.
        """
    private static let ask2 = """
        ...............
        ...............
        .............#.
        ...............
        .............#.
        """
    private static let ask3 = """
        ...............
        ..............#
        .............#.
        ...............
        .............#.
        """
    private static let ask4 = """
        ............##.
        ..............#
        .............#.
        ...............
        .............#.
        """
    private static let sparkBig = """
        ...............
        .............#.
        ............###
        .............#.
        ...............
        """
    private static let sparkSmall = """
        ...........#...
        ...............
        .............#.
        ...............
        ...............
        """
    private static let earUp = """
        ...............
        ...............
        ...............
        ...............
        ..........#....
        """

    // The lower rows: the wombat, facing right.
    private static let usual = """
        ...######.#....
        .###########...
        #############..
        ##########.###.
        ##############.
        #############..
        .############..
        .###....###....
        .###....###....
        ...............
        """
    private static let eyeBack = """
        ...######.#....
        .###########...
        #############..
        #########.####.
        ##############.
        #############..
        .############..
        .###....###....
        .###....###....
        ...............
        """
    private static let eyeAhead = """
        ...######.#....
        .###########...
        #############..
        ###########.##.
        ##############.
        #############..
        .############..
        .###....###....
        .###....###....
        ...............
        """
    private static let eyeShut = """
        ...######.#....
        .###########...
        #############..
        ##############.
        ##############.
        #############..
        .############..
        .###....###....
        .###....###....
        ...............
        """
    private static let leftFoot = """
        ...######.#....
        .###########...
        #############..
        ##########.###.
        ##############.
        #############..
        .############..
        .###....###....
        .###...........
        ...............
        """
    private static let rightFoot = """
        ...######.#....
        .###########...
        #############..
        ##########.###.
        ##############.
        #############..
        .############..
        .###....###....
        ........###....
        ...............
        """
    private static let noEar = """
        ...######......
        .###########...
        #############..
        ##########.###.
        ##############.
        #############..
        .############..
        .###....###....
        .###....###....
        ...............
        """

    public var id: String { rawValue }

    /// The name in the settings.
    public var title: String {
        switch self {
        case .blink:
            "Blink"

        case .dots:
            "Thought Dots"

        case .earTwitch:
            "Ear Twitch"

        case .eyeReads:
            "Reading Eye"

        case .questionMark:
            "Question Mark"

        case .shimmer:
            "Shimmer"

        case .sparkles:
            "Sparkles"

        case .walk:
            "Walk in Place"
        }
    }

    /// The drawings of the movement: `side` lines of `side` cells each, "#" where a cell is filled.
    public var frames: [String] {
        let parts: [(String, String)] = switch self {
        case .blink:
            [(Self.bare, Self.usual), (Self.bare, Self.eyeShut)]

        case .dots:
            [(Self.bare, Self.usual), (Self.dot1, Self.usual), (Self.dot2, Self.usual), (Self.dot3, Self.usual)]

        case .earTwitch:
            [(Self.bare, Self.usual), (Self.earUp, Self.noEar)]

        case .eyeReads:
            [(Self.bare, Self.usual), (Self.bare, Self.eyeBack), (Self.bare, Self.eyeAhead)]

        case .questionMark:
            [Self.bare, Self.ask1, Self.ask2, Self.ask3, Self.ask4].map { ($0, Self.usual) }

        case .shimmer:
            [(Self.bare, Self.usual)]

        case .sparkles:
            [(Self.sparkBig, Self.usual), (Self.sparkSmall, Self.usual)]

        case .walk:
            [(Self.bare, Self.leftFoot), (Self.bare, Self.rightFoot)]
        }
        return parts.map { $0 + "\n" + $1 }
    }

    /// Which of `frames` shows at each beat of one round, as digits.
    public var order: String {
        switch self {
        case .blink:
            "00000000000000000100"

        case .dots:
            "0111222333"

        case .earTwitch:
            "000000000001010"

        case .eyeReads:
            "0000111100002222"

        case .questionMark:
            "0112233444"

        case .shimmer:
            "0"

        case .sparkles:
            "0000011111"

        case .walk:
            "000111"
        }
    }

    /// The frame at `beat`, counted from any start; the rounds repeat.
    public func frame(at beat: Int) -> String {
        frames[frameIndex(at: beat)]
    }

    /// Which of `frames` shows at `beat`, counted from any start.
    public func frameIndex(at beat: Int) -> Int {
        let steps = Array(order)
        let step = steps[(beat % steps.count + steps.count) % steps.count]
        return step.wholeNumberValue ?? 0
    }
}
