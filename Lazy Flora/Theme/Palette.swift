import SwiftUI

enum Palette {
    static let paper     = Color(hex: 0xFBFAF7)
    static let paperDeep = Color(hex: 0xEFEBE3) // slightly darker paper (empty slider track, close button)
    static let ink       = Color(hex: 0x4A3B38) // text, same brown as the pot's eyes

    static let sage      = Color(hex: 0x7FA070)
    static let sageSoft  = Color(hex: 0xE4EDDA)
    static let sageDark  = Color(hex: 0x5F7F52) // icons on light buttons

    static let rose      = Color(hex: 0xD99AA3)
    static let roseSoft  = Color(hex: 0xF9E8EA)
}

extension Color {
    /// Lets you write colors as hex, e.g. Color(hex: 0x7FA070).
    init(hex: UInt, opacity: Double = 1) {
        self.init(
            .sRGB,
            red:   Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8)  & 0xFF) / 255,
            blue:  Double(hex         & 0xFF) / 255,
            opacity: opacity
        )
    }
}

