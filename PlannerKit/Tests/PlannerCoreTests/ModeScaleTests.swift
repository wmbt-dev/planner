import PlannerCore
import Testing

private let ticksPerMode = 4
private let scale = ModeScale(ticksPerMode: ticksPerMode)
private let weekPlace = scale.place(of: .week)
/// A forty-eighth: half of one of the 24 steps between the ticks.
private let halfATick = 0.020833333333

@Test
internal func hasATickForEveryStepBetweenTheModes() {
    #expect(scale.tickCount == 25)
    #expect(ModeScale(ticksPerMode: 3).tickCount == 19)
    // Fewer than one tick a mode would leave a mode without a mark.
    #expect(ModeScale(ticksPerMode: 0).tickCount == 7)
}

@Test(arguments: [
    (ViewMode.agenda, 0.0),
    (.day, 1.0 / 6),
    (.twoDays, 2.0 / 6),
    (.threeDays, 0.5),
    (.week, 4.0 / 6),
    (.month, 5.0 / 6),
    (.year, 1.0),
] as [(ViewMode, Double)])
internal func putsTheMarksEvenlyInZoomOrder(mode: ViewMode, place: Double) {
    #expect(abs(scale.place(of: mode) - place) < 1e-9)
    #expect(scale.mode(at: place) == mode)
}

@Test(arguments: [
    (0.08, ViewMode.agenda),
    (0.09, .day),
    (0.24, .day),
    (0.26, .twoDays),
    (0.42, .threeDays),
    (0.74, .week),
    (0.76, .month),
    (0.92, .year),
    // Past either end, and a place that is no number.
    (-3.0, .agenda),
    (7.0, .year),
    (-Double.infinity, .agenda),
    (Double.infinity, .year),
    (Double.nan, .agenda),
] as [(Double, ViewMode)])
internal func picksTheNearestMode(place: Double, mode: ViewMode) {
    #expect(scale.mode(at: place) == mode)
}

@Test(arguments: [
    (0.0, 100.0, 0.0),
    (25.0, 100.0, 0.25),
    (100.0, 100.0, 1.0),
    (-8.0, 100.0, 0.0),
    (130.0, 100.0, 1.0),
    // A ruler with no length yet.
    (0.0, 0.0, 0.0),
    (5.0, 0.0, 1.0),
])
internal func turnsAnOffsetIntoAPlace(offset: Double, length: Double, place: Double) {
    #expect(scale.place(atOffset: offset, length: length) == place)
}

@Test
internal func marksEveryFourthTick() {
    #expect((0..<scale.tickCount).filter(scale.isMark(tick:)) == [0, 4, 8, 12, 16, 20, 24])
}

@Test(arguments: [
    // The marker on the Week mark, tick 16.
    (16, weekPlace, 6),
    (15, weekPlace, 4),
    (18, weekPlace, 2),
    (19, weekPlace, 0),
    (0, weekPlace, 0),
    // Between two ticks.
    (0, halfATick, 5),
    (1, halfATick, 5),
])
internal func liftsTheTicksBesideTheMarker(tick: Int, marker: Double, sixths: Int) {
    #expect(abs(scale.lift(ofTick: tick, markerAt: marker) - Double(sixths) / 6) < 1e-9)
}
