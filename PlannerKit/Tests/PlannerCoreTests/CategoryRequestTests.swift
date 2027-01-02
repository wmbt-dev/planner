import PlannerCore
import Testing

private let list = [
    ReminderItem(id: "a", title: "Buy milk", calendarID: "inbox"),
    ReminderItem(id: "b", title: "Send invoice", calendarID: "inbox", tags: ["work", "urgent"]),
    ReminderItem(id: "c", title: "Water plants", calendarID: "inbox", isCompleted: true),
    ReminderItem(id: "d", title: "Call \"Ann\"", calendarID: "inbox"),
    ReminderItem(id: "e", title: "Mow the lawn", calendarID: "inbox", tags: ["home"]),
]

/// Only the titles of the open reminders without a category are sent, under numbers.
@Test
internal func categoryRequestSendsTitlesUnderNumbers() {
    let request = CategoryRequest(list: list)

    #expect(request.reminders.map(\.id) == ["a", "d"])
    #expect(request.categories == ["home", "work"])
    #expect(
        request.text == #"{"categories":["home","work"],"reminders":[{"id":"1","title":"Buy milk"},"#
            + #"{"id":"2","title":"Call \"Ann\""}]}"#
    )
}

@Test(arguments: [
    (
        #"{"categories":[{"id":"1","category":"shopping"},{"id":"2","category":"Family calls"}]}"#,
        ["a: shopping", "d: Family-calls"]
    ),
    // A reminder that was not sent, a second answer for one, and no category are dropped.
    (
        #"{"categories":[{"id":"3","category":"x"},{"id":"0","category":"x"},{"id":"a","category":"x"},"#
            + #"{"id":"2","category":"home"},{"id":"2","category":"work"},{"id":"1","category":" "}]}"#,
        ["d: home"]
    ),
    (#"{"categories":[]}"#, []),
])
internal func categoryAnswerIsCheckedAgainstTheRequest(answer: String, expected: [String]) throws {
    let proposals = try CategoryRequest(list: list).proposals(from: answer)

    #expect(proposals.map { "\($0.reminder.id): \($0.category)" } == expected)
}

@Test(arguments: ["", "shopping", #"{"categories":[{"id":1,"category":"x"}]}"#, #"{"summary":"x"}"#])
internal func unreadableCategoryAnswerThrows(answer: String) {
    #expect(throws: (any Error).self) {
        try CategoryRequest(list: list).proposals(from: answer)
    }
}
