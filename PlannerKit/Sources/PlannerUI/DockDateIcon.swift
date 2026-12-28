#if os(macOS)
import AppKit
import SwiftUI

/// The app icon for the Dock with today's month and date on its page, light or dark, drawn while the app runs.
/// The look is the one picked in design/icon-date-concepts.html; `AppIcon.icon` is the same page without the text.
/// shortcut: a quit app shows the plain icon; a Dock tile plug-in (a target of its own in Xcode) would keep the date.
internal struct DockDateIcon: View {
    // The icon grid of macOS: the page is 824 of the 1024 points, centred. The rest are shares of the page.
    private static let pageShare = 0.805
    private static let cornerShare = 0.225
    private static let bandShare = 0.258
    private static let monthSize = 0.175
    private static let monthTracking = 0.017
    private static let numberSize = 0.625
    private static let numberLift = 0.025
    private static let shadowShare = 0.012
    private static let shadowOpacity = 0.3
    private static let half = 0.5
    private static let lightPage: UInt32 = 0xFFFFFF
    private static let darkPage: UInt32 = 0x1C1C1E
    /// Planner Dev (docs/testflight.md) has an orange band, as its icon has, so the two apps differ in the Dock.
    private static let isDev = Bundle.main.bundleIdentifier?.hasSuffix(".dev") ?? false
    private static let prodLightBand: UInt32 = 0x007AFF
    private static let prodDarkBand: UInt32 = 0x0A84FF
    private static let devLightBand: UInt32 = 0xFF9500
    private static let devDarkBand: UInt32 = 0xFF9F0A
    private static let lightBand = isDev ? devLightBand : prodLightBand
    private static let darkBand = isDev ? devDarkBand : prodDarkBand
    private static let lightInk: UInt32 = 0x222222

    internal let date: Date
    internal let isDark: Bool

    internal var body: some View {
        GeometryReader { geometry in
            let page = geometry.size.width * Self.pageShare
            let band = page * Self.bandShare
            ZStack(alignment: .top) {
                Color(hex: isDark ? Self.darkPage : Self.lightPage)
                Color(hex: isDark ? Self.darkBand : Self.lightBand)
                    .frame(height: band)
                    .overlay {
                        Text(date, format: .dateTime.month(.abbreviated))
                            .textCase(.uppercase)
                            .font(.system(size: page * Self.monthSize, weight: .bold))
                            .tracking(page * Self.monthTracking)
                            .foregroundStyle(.white)
                    }
                Text(date, format: .dateTime.day())
                    .font(.system(size: page * Self.numberSize, weight: .medium, design: .rounded))
                    .foregroundStyle(isDark ? Color.white : Color(hex: Self.lightInk))
                    .frame(maxHeight: .infinity)
                    .padding(.top, band)
                    .offset(y: -page * Self.numberLift)
            }
            .frame(width: page, height: page)
            .clipShape(.rect(cornerRadius: page * Self.cornerShare, style: .continuous))
            .shadow(
                color: .black.opacity(Self.shadowOpacity),
                radius: page * Self.shadowShare,
                y: page * Self.shadowShare
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
#endif
