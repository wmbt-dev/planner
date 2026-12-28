import Foundation
import PlannerCore
import Testing

private let googleNote = """
    <b>Weekly sync</b><br>Agenda:<ul><li>Roadmap &amp; hiring</li><li><i>Budget</i> for <u>Q1</u>\
    <ul><li>Travel</li></ul></li></ul><br>Notes: <a href="https://docs.google.com/document/d/abc/edit">Team notes</a>
    """

private let googleZoomNote = """
    Kickoff with the agency.<br><br>──────────<br>Sam Lee is inviting you to a scheduled Zoom meeting.<br><br>\
    Join Zoom Meeting<br><a href="https://acme.zoom.us/j/123?pwd=abc">https://acme.zoom.us/j/123?pwd=abc</a>\
    <br><br>Meeting ID: 123 4567 8901<br>──────────
    """

/// Google keeps typed line breaks beside the few tags its editor adds.
private let googleTypedNote = "Bring the contract.\nDraft: <a href=\"https://example.com/draft\">here</a>\n\nSee you"

private let exchangeNote = """
    <html><head><meta http-equiv="Content-Type" content="text/html; charset=utf-8">\
    <style>p.MsoNormal { margin:0 }</style></head><body lang="EN-US"><div class="WordSection1">\r
    <p class="MsoNormal">Hi all,<o:p></o:p></p>\r
    <p class="MsoNormal"><o:p>&nbsp;</o:p></p>\r
    <p class="MsoNormal">Please review the <strong>Q1 plan</strong>\r
    before we meet.</p>\r
    <ol><li>Costs</li><li>Timeline</li></ol>\r
    <blockquote><p>As agreed in March</p></blockquote><h2>Join</h2>\
    <p><a href="https://teams.microsoft.com/l/meetup-join/19%3ameeting">Join Microsoft Teams Meeting</a>\
    <img src="https://tracker.example.com/pixel.gif" width="1" height="1"></p>\
    <script>alert(1)</script><!-- a > comment --><pre>  one\n  two</pre></div></body></html>
    """

/// A note as one line: blocks joined by " | ", each with its marker, and styled runs as {marks:text}.
private func shown(_ source: String) -> String {
    FormattedNote(source).blocks
        .map { block in
            let runs = block.text.runs.map { run in
                let intent = run.inlinePresentationIntent ?? []
                var marks = intent.contains(.stronglyEmphasized) ? "b" : ""
                marks += intent.contains(.emphasized) ? "i" : ""
                marks += intent.contains(.strikethrough) ? "s" : ""
                marks += intent.contains(.code) ? "c" : ""
                marks += run[NoteUnderline.self] == true ? "u" : ""
                marks += run.link.map { "@" + $0.absoluteString } ?? ""
                let text = String(block.text[run.range].characters).replacing("\n", with: "⏎")
                return marks.isEmpty ? text : "{\(marks):\(text)}"
            }
            return String(repeating: "  ", count: block.indent) + marker(block.kind) + runs.joined()
        }
        .joined(separator: " | ")
}

private func marker(_ kind: NoteBlock.Kind) -> String {
    switch kind {
    case .bullet:
        "- "

    case .code:
        "``` "

    case .heading(let level):
        "h\(level) "

    case .numbered(let number):
        "\(number). "

    case .paragraph:
        ""

    case .quote:
        "> "

    case .task(let isDone):
        isDone ? "[x] " : "[ ] "
    }
}

private let markdownCases: [(String, String)] = [
    ("", ""),
    ("Plain text", "Plain text"),
    ("**Bold**, *italic*, ~~gone~~ and `code`", "{b:Bold}, {i:italic}, {s:gone} and {c:code}"),
    ("See [the doc](https://example.com/doc).", "See {@https://example.com/doc:the doc}."),
    ("# Plan\n\n## Later\ntext", "h1 Plan | h2 Later | text"),
    (
        "- milk\n- [ ] call **Sam**\n- [x] book room\n    - nested\n      more\n1. one\n2) two",
        "- milk | [ ] call {b:Sam} | [x] book room |   - nested⏎more | 1. one | 2. two"
    ),
    ("> quoted\n> more\n\nafter", "> quoted⏎more | after"),
    ("line one\r\nline two\n\n\nnext", "line one⏎line two | next"),
    ("```swift\nlet a = *b*\n\n  x < y\n```\nafter", "``` let a = *b*⏎⏎  x < y | after"),
    // Bare addresses are links; other schemes are not.
    ("Join https://zoom.us/j/123 now", "Join {@https://zoom.us/j/123:https://zoom.us/j/123} now"),
    ("[run](javascript:alert(1)) [open](file:///etc/passwd)", "run open"),
    // Plain text is not mangled.
    (
        "a < b, 2 * 3 * 4, snake_case_name, x <3 y, if a<b && c>d",
        "a < b, 2 * 3 * 4, snake_case_name, x <3 y, if a<b && c>d"
    ),
    ("#52 is paused\n#tag", "#52 is paused⏎#tag"),
    ("`a<x>c` and <y>, one ` then x<y>z", "{c:a<x>c} and <y>, one ` then x<y>z"),
    ("Sam <sam@acme.com>", "Sam <{@mailto:sam@acme.com:sam@acme.com}>"),
]

private let htmlCases: [(String, String)] = [
    (
        googleNote,
        """
        {b:Weekly sync}⏎Agenda: | - Roadmap & hiring | - {i:Budget} for {u:Q1} |   - Travel \
        | Notes: {@https://docs.google.com/document/d/abc/edit:Team notes}
        """
    ),
    (
        googleZoomNote,
        """
        Kickoff with the agency.⏎⏎──────────⏎Sam Lee is inviting you to a scheduled Zoom meeting.⏎⏎Join Zoom Meeting⏎\
        {@https://acme.zoom.us/j/123?pwd=abc:https://acme.zoom.us/j/123?pwd=abc}⏎⏎Meeting ID: 123 4567 8901⏎──────────
        """
    ),
    (googleTypedNote, "Bring the contract.⏎Draft: {@https://example.com/draft:here}⏎⏎See you"),
    (
        exchangeNote,
        """
        Hi all, | Please review the {b:Q1 plan} before we meet. | 1. Costs | 2. Timeline | > As agreed in March \
        | h2 Join | {@https://teams.microsoft.com/l/meetup-join/19%3ameeting:Join Microsoft Teams Meeting} \
        | ```   one⏎  two
        """
    ),
    (
        "<span style=\"color:red\">Red</span> &lt;tag&gt; &#8364;5 &#x41; &unknown; a < b<br>",
        "Red <tag> €5 A &unknown; a < b"
    ),
    ("<P>One</P><p>Two <S>old</S> <code>x</code></p>", "One | Two {s:old} {c:x}"),
    ("<a href='javascript:alert(1)'>run</a><br/><a href=https://example.com>go</a>", "run⏎{@https://example.com:go}"),
]

@Test(arguments: markdownCases)
internal func readsMarkdown(source: String, expected: String) {
    #expect(shown(source) == expected)
}

@Test(arguments: htmlCases)
internal func readsHTML(source: String, expected: String) {
    #expect(shown(source) == expected)
}
