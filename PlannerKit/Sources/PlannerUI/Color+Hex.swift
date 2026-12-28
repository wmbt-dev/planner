import SwiftUI

extension Color {
    /// Creates a colour from 0xRRGGBB, the form `CalendarInfo.colorHex` uses.
    internal init(hex: UInt32) {
        let channelMax = 255.0
        let mask: UInt32 = 0xFF
        let redShift: UInt32 = 16
        let greenShift: UInt32 = 8
        self.init(
            red: Double((hex >> redShift) & mask) / channelMax,
            green: Double((hex >> greenShift) & mask) / channelMax,
            blue: Double(hex & mask) / channelMax
        )
    }
}
