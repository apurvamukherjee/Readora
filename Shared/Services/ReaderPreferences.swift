import Foundation
import Observation

enum ReaderTheme: String, Codable, CaseIterable, Identifiable, Sendable {
    case paper, sepia, ivory, dark, black
    var id: Self { self }
    var label: String { rawValue.capitalized }
    var isDark: Bool { self == .dark || self == .black }

    var background: UInt32 {
        switch self {
        case .paper: 0xFFFFFF
        case .sepia: 0xF4E8D0
        case .ivory: 0xFBF8EF
        case .dark: 0x12151B
        case .black: 0x000000
        }
    }

    var foreground: UInt32 {
        switch self {
        case .paper: 0x1B1D22
        case .sepia: 0x43351F
        case .ivory: 0x2A2822
        case .dark: 0xE8EAF0
        case .black: 0xD6D8DE
        }
    }
}

enum ReaderFont: String, Codable, CaseIterable, Identifiable, Sendable {
    case newYork, georgia, charter, system, mono
    var id: Self { self }

    var label: String {
        switch self {
        case .newYork: "New York"
        case .georgia: "Georgia"
        case .charter: "Charter"
        case .system: "San Francisco"
        case .mono: "Mono"
        }
    }

    var css: String {
        switch self {
        case .newYork: "ui-serif, Georgia, serif"
        case .georgia: "Georgia, serif"
        case .charter: "Charter, Georgia, serif"
        case .system: "-apple-system, sans-serif"
        case .mono: "ui-monospace, Menlo, monospace"
        }
    }
}

struct ReaderSettings: Codable, Equatable, Sendable {
    var theme = ReaderTheme.dark
    var font = ReaderFont.newYork
    var size = 19.0
    var lineSpacing = 1.65
    var width = 680.0
    var paragraphSpacing = 1.0
    var singlePage = false
    var twoPages = false

    var cssVariables: [String: String] {
        [
            "--bg": String(format: "#%06X", theme.background), "--fg": String(format: "#%06X", theme.foreground),
            "--muted": theme.isDark ? "#969EAD" : "#6B6A66", "--link": theme.isDark ? "#A5B4FC" : "#3F51B5",
            "--font": font.css, "--size": "\(size)px", "--leading": "\(lineSpacing)",
            "--width": "\(width)px", "--gap": "\(paragraphSpacing)em"
        ]
    }
}

@MainActor @Observable
final class ReaderPreferences {
    private static let key = "reader.settings"
    var settings: ReaderSettings {
        didSet { UserDefaults.standard.set(try? JSONEncoder().encode(settings), forKey: Self.key) }
    }

    init() {
        let data = UserDefaults.standard.data(forKey: Self.key)
        settings = data.flatMap { try? JSONDecoder().decode(ReaderSettings.self, from: $0) } ?? ReaderSettings()
    }
}
