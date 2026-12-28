import SwiftUI

/// A date in mixed weights with the year in the accent colour, in the order of the user's locale.
internal struct DateTitle: View {
    private static let smallestScale = 0.6

    internal let date: Date
    /// The fields to show, such as weekday, day, month and year.
    internal let fields: Date.FormatStyle

    @Environment(\.dynamicTypeSize)
    private var typeSize

    private var title: AttributedString {
        var text = date.formatted(fields.attributed)
        for run in text.runs {
            switch run.dateField {
            case .day, .month:
                text[run.range].inlinePresentationIntent = .stronglyEmphasized

            case .year:
                text[run.range].foregroundColor = .accentColor

            default:
                break
            }
        }
        // The weights already set the parts apart.
        while let comma = text.range(of: ",") {
            text.removeSubrange(comma)
        }
        return text
    }

    internal var body: some View {
        Text(title)
            .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
            .minimumScaleFactor(Self.smallestScale)
            .accessibilityAddTraits(.isHeader)
    }
}
