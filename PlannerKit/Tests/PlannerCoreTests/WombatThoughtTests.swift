import PlannerCore
import Testing

@Test(arguments: WombatThought.allCases)
internal func everyFrameIsASquareAndEveryBeatHasOne(thought: WombatThought) {
    for frame in thought.frames {
        let lines = frame.split(separator: "\n")
        #expect(lines.count == WombatThought.side)
        #expect(lines.allSatisfy { $0.count == WombatThought.side })
    }
    #expect(thought.order.allSatisfy { ($0.wholeNumberValue ?? .max) < thought.frames.count })
    #expect(thought.frame(at: -1) == thought.frame(at: thought.order.count - 1))
}

@Test(arguments: WombatThought.allCases)
internal func everyFrameHasALineDrawingThatFitsItsSquare(thought: WombatThought) {
    #expect(thought.lineFrames.count == thought.frames.count)
    #expect(thought.lineFrame(at: -1) == thought.lineFrames[thought.frameIndex(at: thought.order.count - 1)])
    let across = WombatLineFrame.left...(WombatLineFrame.left + WombatLineFrame.side)
    let down = WombatLineFrame.top...(WombatLineFrame.top + WombatLineFrame.side)
    let pointsOfLetter: [Character: Int] = ["M": 1, "L": 1, "Q": 2, "C": 3, "Z": 0]
    for frame in thought.lineFrames {
        #expect(!frame.strokes.isEmpty)
        for path in [frame.strokes, frame.thin, frame.fills] {
            let steps = WombatLineFrame.steps(of: path)
            #expect(steps.first.map { $0.command == "M" } ?? true)
            #expect(steps.allSatisfy { pointsOfLetter[$0.command] == $0.points.count })
            #expect(steps.flatMap(\.points).allSatisfy { across.contains($0.x) && down.contains($0.y) })
        }
    }
}

@Test(arguments: [
    ("", "", [[Double]]()),
    ("M 1,2 L 3.5,-4 Z", "MLZ", [[1, 2], [3.5, -4], []]),
    ("M 1,2\n  Q 3,4 5,6 C 1,1 2,2 3,3", "MQC", [[1, 2], [3, 4, 5, 6], [1, 1, 2, 2, 3, 3]]),
    ("9,9 M 1,2 x,y 7", "M", [[1, 2]]),
])
internal func aLinePathIsReadAsLettersWithTheirPoints(path: String, letters: String, numbers: [[Double]]) {
    let steps = WombatLineFrame.steps(of: path)
    #expect(String(steps.map(\.command)) == letters)
    #expect(steps.map { $0.points.flatMap { [$0.x, $0.y] } } == numbers)
}
