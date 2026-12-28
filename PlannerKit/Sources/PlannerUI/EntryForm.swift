import SwiftUI

/// A popover grows with its rows up to this height, then scrolls.
private let popoverMaxHeight = 620.0

/// The layout of the editor and the details pane: a header with the title, the rows of fields, and what follows.
/// On the Mac the rows are the system's form in columns, labels on the left, as in Calendar; that form does not
/// scroll, so it sits in a scroll view. Elsewhere it is the system's grouped form, which scrolls by itself.
internal struct EntryForm<Header: View, Rows: View, Footer: View>: View {
    /// Off in the popover, which then takes the height of its rows and scrolls only past `popoverMaxHeight`.
    internal var scrolls = true
    @ViewBuilder internal let header: Header
    @ViewBuilder internal let rows: Rows
    @ViewBuilder internal let footer: Footer

    #if os(macOS)
    /// The height of the rows, once measured.
    @State private var contentHeight: Double?
    #endif

    internal var body: some View {
        #if os(macOS)
        ScrollView {
            content
                .onGeometryChange(for: Double.self) { geometry in
                    geometry.size.height
                } action: { height in
                    contentHeight = height
                }
        }
        .scrollBounceBehavior(.basedOnSize)
        // A scroll view has no height of its own, so the popover gets the one of its rows.
        .frame(height: scrolls ? nil : contentHeight.map { min($0, popoverMaxHeight) })
        #else
        Form {
            Section { header }
            Section { rows }
            Section { footer }
        }
        #endif
    }

    #if os(macOS)
    private var content: some View {
        VStack(alignment: .leading) {
            header
            Form { rows }
                // Menus and pickers as wide as the text fields, so the values form one column.
                .buttonSizing(.flexible)
            footer
        }
        .padding()
    }
    #endif
}
