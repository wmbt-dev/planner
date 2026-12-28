import Foundation
import PlannerCore
import Testing

private let hoursPerDay = 24
private let year = 2_026
private let morning = 9

/// 09:00 in Berlin on `day` of `month` 2026.
private func berlinNine(month: Int, day: Int) throws -> Date {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
    return try #require(calendar.date(from: DateComponents(year: year, month: month, day: day, hour: morning)))
}

/// Zones a half and three quarters of an hour off, and both sides of the clock changes of New York (8 March),
/// Berlin (29 March) and Lord Howe, whose summer time moves the clock by half an hour.
@Test(arguments: [
    ("Asia/Kolkata", 12, 24, 13, 30),
    ("Asia/Kolkata", 7, 1, 12, 30),
    ("Asia/Kathmandu", 12, 24, 13, 45),
    ("America/New_York", 3, 1, 3, 0),
    ("America/New_York", 3, 10, 4, 0),
    ("America/New_York", 3, 30, 3, 0),
    ("Australia/Lord_Howe", 12, 24, 19, 0),
    ("Australia/Lord_Howe", 7, 1, 17, 30),
    ("Not/AZone", 12, 24, 8, 0),
])
internal func clockOfAZoneAtNineInBerlin(zoneID: String, month: Int, day: Int, hour: Int, minute: Int) throws {
    let nine = try berlinNine(month: month, day: day)

    let mark = ExtraTimeZone(id: zoneID).mark(at: nine)

    #expect(mark.instant == nine)
    #expect(mark.hour == hour)
    #expect(mark.minute == minute)
}

/// New York skips 02:00 on 8 March 2026, which is 08:00 in Berlin; it repeats 01:00 on 1 November, at 07:00.
@Test(arguments: [(3, 8, [0, 1, 3, 4]), (11, 1, [1, 1, 2, 3]), (12, 24, [0, 1, 2, 3])])
internal func hourMarksFollowAClockChangeOfTheZone(month: Int, day: Int, expected: [Int]) throws {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
    let dayStart = calendar.startOfDay(for: try berlinNine(month: month, day: day))

    let marks = ExtraTimeZone(id: "America/New_York").hourMarks(from: dayStart, count: hoursPerDay)

    #expect(marks.count == hoursPerDay)
    #expect(marks[6...9].map(\.hour) == expected)
    #expect(marks.allSatisfy { $0.minute == 0 })
}

/// The grid's own day changes its clock: the lines stay an hour apart, and so do the labels of the other zone.
@Test
internal func hourMarksOnALocalClockChangeDay() throws {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = try #require(TimeZone(identifier: "Europe/Berlin"))
    let dayStart = calendar.startOfDay(for: try berlinNine(month: 3, day: 29))

    let marks = ExtraTimeZone(id: "Asia/Kolkata").hourMarks(from: dayStart, count: hoursPerDay)

    #expect(marks.prefix(4).map(\.hour) == [4, 5, 6, 7])
    #expect(marks.last?.hour == 3)
    #expect(marks.allSatisfy { $0.minute == 30 })
    #expect(ExtraTimeZone(id: "Asia/Kolkata").hourMarks(from: dayStart, count: -1).isEmpty)
}

@Test(arguments: [
    ("America/New_York", "NYC", "NYC"),
    ("America/New_York", "", "New York"),
    ("America/Argentina/Buenos_Aires", "  ", "Buenos Aires"),
    ("UTC", "", "UTC"),
    ("Asia/Kolkata", " Team ", "Team"),
])
internal func titleIsTheLabelOrTheCity(zoneID: String, label: String, expected: String) {
    #expect(ExtraTimeZone(id: zoneID, label: label).title == expected)
}

@Test
internal func listIsSavedInOrderAndDropsWhatCannotBeRead() {
    let list = [ExtraTimeZone(id: "Asia/Kolkata", label: "Team"), ExtraTimeZone(id: "America/New_York")]

    #expect(ExtraTimeZone.list(data: ExtraTimeZone.data(list)) == list)
    #expect(ExtraTimeZone.list(data: ExtraTimeZone.data(list + [ExtraTimeZone(id: "Not/AZone")])) == list)
    #expect(ExtraTimeZone.list(data: Data()).isEmpty)
    #expect(ExtraTimeZone.list(data: Data("{}".utf8)).isEmpty)
}
