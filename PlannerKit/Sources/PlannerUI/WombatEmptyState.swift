import PlannerCore
import SwiftUI

/// The wombat with a line of text, for a screen or a list row that has nothing to show.
public struct WombatEmptyState: View {
    private let mood: WombatMood
    private let isRow: Bool
    /// Words for a place the mood's own do not fit.
    private let custom: (title: LocalizedStringKey, detail: LocalizedStringKey)?
    @AppStorage(WombatStyle.defaultsKey)
    private var style = WombatStyle.pixel
    @ScaledMetric private var height = 96.0
    @ScaledMetric(relativeTo: .callout)
    private var rowHeight = 22.0

    public var body: some View {
        if isRow {
            Label {
                Text(title)
            } icon: {
                image(height: rowHeight)
            }
        } else {
            ContentUnavailableView {
                Label {
                    Text(title)
                } icon: {
                    image(height: height)
                }
            } description: {
                Text(detail)
            }
        }
    }

    private var title: LocalizedStringKey {
        if let custom {
            return custom.title
        }
        return switch mood {
        case .allDone:
            "All Done"

        case .noResults:
            "No Results"

        case .nothingPlanned:
            "Nothing Planned"
        }
    }

    private var detail: LocalizedStringKey {
        if let custom {
            return custom.detail
        }
        return switch mood {
        case .allDone:
            "Every reminder is ticked off."

        case .noResults:
            "Check the spelling or try a new search."

        case .nothingPlanned:
            "Enjoy the quiet."
        }
    }

    /// The wombat in `mood`. With `isRow` it is one line, the wombat small beside the title, for a row of a list.
    public init(_ mood: WombatMood, isRow: Bool = false) {
        self.mood = mood
        self.isRow = isRow
        custom = nil
    }

    /// The wombat in `mood` over a title and a line of text of the caller's.
    public init(_ mood: WombatMood, title: LocalizedStringKey, detail: LocalizedStringKey) {
        self.mood = mood
        isRow = false
        custom = (title, detail)
    }

    /// The drawings are in the app's asset catalog. Decorative: the text beside it says it all.
    private func image(height: Double) -> some View {
        Image(decorative: mood.imageName(in: style), bundle: .main)
            .resizable()
            .scaledToFit()
            .frame(height: height)
            .foregroundStyle(.secondary)
    }
}
