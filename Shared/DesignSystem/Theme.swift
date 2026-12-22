import SwiftUI

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255, blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

enum Theme {
    static let obsidian = Color(hex: 0x090A0D)
    static let background = Color(hex: 0x12151B)
    static let surface = Color(hex: 0x1B2029)
    static let elevated = Color(hex: 0x272E39)
    static let accent = Color(hex: 0xA5B4FC)
    static let accentOnLight = Color(hex: 0x3F51B5)
    static let text = Color(hex: 0xE8EAF0)
    static let secondaryText = Color(hex: 0x969EAD)
    static let border = Color.white.opacity(0.08)

    static let radius: CGFloat = 16
    static let writing = Font.system(.title3, design: .serif)

    static func color(_ category: Highlight.Category) -> Color {
        switch category {
        case .important: Color(hex: 0xFACC15)
        case .idea: Color(hex: 0x60A5FA)
        case .question: Color(hex: 0xC084FC)
        case .action: Color(hex: 0x4ADE80)
        case .reference: Color(hex: 0xFB923C)
        }
    }
}
