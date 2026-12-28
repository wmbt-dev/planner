#if os(iOS)
/// The icons the Home Screen can show for the app. iOS cannot draw the date on one, as the Dock of the Mac does.
internal enum AppIconChoice: String, Identifiable {
    case agenda = "IconAgenda"
    case month = "IconMonth"
    case standard = "AppIcon"
    case timeline = "IconTimeline"
    case wombatAsleepBlue = "IconWombatAsleepBlue"
    case wombatAsleepNight = "IconWombatAsleepNight"
    case wombatBig = "IconWombatBig"
    case wombatBigBlue = "IconWombatBigBlue"
    case wombatBlue = "IconWombatBlue"
    case wombatNight = "IconWombatNight"

    /// In the order the settings show them.
    internal static let shown: [Self] = [
        .standard, .timeline, .month, .agenda,
        .wombatBig, .wombatBigBlue, .wombatBlue, .wombatNight, .wombatAsleepBlue, .wombatAsleepNight,
    ]

    internal var id: String { rawValue }

    /// The name the system knows the icon by; `nil` is the app's own.
    internal var iconName: String? {
        self == .standard ? nil : rawValue
    }

    internal var title: String {
        switch self {
        case .agenda:
            "Agenda"

        case .month:
            "Month"

        case .standard:
            "Plain"

        case .timeline:
            "Timeline"

        case .wombatAsleepBlue:
            "Sleeping Wombat, Blue"

        case .wombatAsleepNight:
            "Sleeping Wombat, Night"

        case .wombatBig:
            "Wombat"

        case .wombatBigBlue:
            "Blue Wombat"

        case .wombatBlue:
            "Wombat on Blue"

        case .wombatNight:
            "Wombat at Night"
        }
    }
}
#endif
