import PlannerCore
import SwiftUI

/// The "What's New" page: the notes of the changelog bundled with the app, the newest on top, in a sheet.
internal struct WhatsNewView: View {
    #if os(macOS)
    private static let width = 480.0
    private static let height = 520.0
    #endif

    /// Read once. The file is the repository's `CHANGELOG.md`, so everything in it is in the running build.
    internal static let notes = ReleaseNotes(
        markdown: Bundle.module.url(forResource: "CHANGELOG", withExtension: "md")
            .flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? ""
    )

    @Environment(\.dismiss)
    private var dismiss

    internal var body: some View {
        NavigationStack {
            List {
                ForEach(Self.notes.releases, id: \.title) { release in
                    Section(release.title) {
                        ForEach(release.groups, id: \.title) { group in
                            Text(group.title)
                                .font(.headline)
                                .accessibilityAddTraits(.isHeader)
                            ForEach(group.lines, id: \.self) { Text($0) }
                        }
                    }
                }
            }
            .navigationTitle("What's New")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        #if os(macOS)
        .frame(width: Self.width, height: Self.height)
        #endif
    }
}
