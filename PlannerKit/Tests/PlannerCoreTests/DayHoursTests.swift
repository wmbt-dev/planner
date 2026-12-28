import PlannerCore
import Testing

/// Now and the first entry, and the hour expected at the top with ten hours on screen and a day from 8 to 20.
@Test(arguments: zip(
    [
        // Another day: its start, or its first entry when that is earlier.
        (nil, nil),
        (nil, 6.5),
        (nil, 11.0),
        // Today: now in the middle.
        (14.0, nil),
        // In the morning the start of the day stays at the top, and an earlier entry moves it up.
        (9.0, nil),
        (9.0, 7.0),
        // In the evening the end of the day stays at the bottom.
        (19.0, nil),
        // Outside the day now is in the middle, as far as the day reaches.
        (23.0, nil),
        (2.0, nil),
    ] as [(Double?, Double?)],
    [8.0, 6.5, 8.0, 9.0, 8.0, 7.0, 10.0, 14.0, 0.0]
))
internal func gridOpensAtTheHourOfTheDay(times: (now: Double?, firstEntry: Double?), expected: Double) {
    let top = DayHours.openingHour(now: times.now, firstEntry: times.firstEntry, start: 8, end: 20, visible: 10)

    #expect(top == expected)
}

@Test
internal func aScreenTallerThanTheDayOpensAtMidnight() {
    #expect(DayHours.openingHour(now: 14, firstEntry: nil, start: 8, end: 20, visible: 30) == 0)
}
