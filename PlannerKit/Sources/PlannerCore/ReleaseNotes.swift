import Foundation

/// The repository's `CHANGELOG.md` as the "What's New" page shows it: a section for each `## ` heading, newest
/// first as in the file, with a group for each `### ` heading under it and a line for each `- ` item.
public struct ReleaseNotes: Sendable, Equatable {
    /// What one version brought, or what is merged and not released yet.
    public struct Release: Sendable, Equatable {
        /// The heading: a version such as "1.1", or "Unreleased".
        public let title: String
        /// The groups that have lines, in the order of the file.
        public let groups: [Group]
    }

    /// The lines under one heading of a release, such as "New" or "Fixed".
    public struct Group: Sendable, Equatable {
        /// The heading, such as "New".
        public let title: String
        /// The items, without their dash. Plain text: Markdown inside a line is not read.
        public let lines: [String]
    }

    /// The defaults key of the version whose notes this device has seen.
    public static let seenVersionKey = "whatsNewSeenVersion"

    /// The releases that have lines. Text outside the headings and items, such as the introduction, is left out.
    public let releases: [Release]

    /// Reads the text of the changelog. An item is one line; an item before the first group heading is dropped.
    public init(markdown: String) {
        var found: [(title: String, groups: [(title: String, lines: [String])])] = []
        for line in markdown.split(whereSeparator: \.isNewline) {
            let text = { (prefix: String) in line.dropFirst(prefix.count).trimmingCharacters(in: .whitespaces) }
            if line.hasPrefix("## ") {
                found.append((text("## "), []))
            } else if line.hasPrefix("### "), let release = found.indices.last {
                found[release].groups.append((text("### "), []))
            } else if line.hasPrefix("- "), let release = found.indices.last,
                      let group = found[release].groups.indices.last {
                found[release].groups[group].lines.append(text("- "))
            }
        }
        releases = found.compactMap { release in
            let groups = release.groups.filter { !$0.lines.isEmpty }.map { Group(title: $0.title, lines: $0.lines) }
            return groups.isEmpty ? nil : Release(title: release.title, groups: groups)
        }
    }

    /// Whether the page opens by itself: once the running version is another than the one seen last. A device
    /// that has seen none is a first install, where everything is new and nothing is news.
    public static func showsAfterUpdate(seen: String?, running: String) -> Bool {
        seen != nil && seen != running
    }
}
