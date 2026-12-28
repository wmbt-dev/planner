import Foundation

extension Fixtures {
    private static let overdueDays = -2
    private static let laterDays = 10
    private static let parcelHour = 14

    /// Reminders of the fixture account's Inbox list, due around `today`, for the Reminders view.
    public static func reminders(today: Date, calendar: Calendar = .current) -> [ReminderItem] {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = calendar.timeZone
        func due(in days: Int, hour: Int? = nil) -> DateComponents {
            let day = gregorian.date(byAdding: .day, value: days, to: today) ?? today
            var components = gregorian.dateComponents([.year, .month, .day], from: day)
            components.hour = hour
            return components
        }
        let inbox = "inbox"
        return [
            ReminderItem(
                id: "reminder-invoice",
                title: "Send invoice",
                calendarID: inbox,
                due: due(in: overdueDays),
                priority: .high
            ),
            ReminderItem(
                id: "reminder-parcel",
                title: "Pick up parcel",
                calendarID: inbox,
                due: due(in: 0, hour: parcelHour)
            ),
            ReminderItem(id: "reminder-passport", title: "Renew passport", calendarID: inbox, due: due(in: laterDays)),
            ReminderItem(id: "reminder-plumber", title: "Call the plumber", calendarID: inbox, priority: .medium),
            ReminderItem(id: "reminder-flights", title: "Book flights", calendarID: inbox),
            ReminderItem(
                id: "reminder-plants",
                title: "Water the plants",
                calendarID: inbox,
                due: due(in: -1),
                isCompleted: true
            ),
        ]
    }
}
