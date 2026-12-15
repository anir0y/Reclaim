import SwiftUI
import AppKit

// MARK: - Appearance Preference

enum AppearanceMode: String, CaseIterable, Identifiable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"
    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

// MARK: - Adaptive Color Helpers

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }

    static func adaptive(light: UInt32, dark: UInt32, opacity: Double = 1) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            let hex = isDark ? dark : light
            return NSColor(
                srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: opacity
            )
        })
    }
}

// MARK: - Elevated macOS Craft Theme

enum Theme {
    /// Brand accent: refined Teal-Emerald
    static let accent = Color.adaptive(light: 0x0D9488, dark: 0x2DD4BF)
    static let accentSecondary = Color.adaptive(light: 0x059669, dark: 0x34D399)
    static let ember = Color.adaptive(light: 0xEA580C, dark: 0xFB923C)

    static var brandGradient: LinearGradient {
        LinearGradient(
            colors: [accent, accentSecondary],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    /// Layered semantic surfaces (clear separation between canvas, sidebar, and elevated cards)
    static let bg = Color.adaptive(light: 0xF6F7F9, dark: 0x0F1115)
    static let sidebar = Color.adaptive(light: 0xEEF0F4, dark: 0x13161C)
    static let card = Color.adaptive(light: 0xFFFFFF, dark: 0x181B22)
    static let cardHi = Color.adaptive(light: 0x0F172A, dark: 0xFFFFFF, opacity: 0.045)
    static let line = Color.adaptive(light: 0x0F172A, dark: 0xFFFFFF, opacity: 0.09)

    /// Semantic text hierarchy
    static let text2 = Color.secondary
    static let text3 = Color(nsColor: .tertiaryLabelColor)

    /// Status colors
    static let safe = Color.adaptive(light: 0x16A34A, dark: 0x34D399)
    static let review = Color.adaptive(light: 0xD97706, dark: 0xFBBF24)
    static let danger = Color.adaptive(light: 0xDC2626, dark: 0xF87171)

    static func color(_ groupID: String) -> Color {
        switch groupID {
        case "apps": Color.adaptive(light: 0x2563EB, dark: 0x60A5FA)
        case "appData": Color.adaptive(light: 0x0284C7, dark: 0x38BDF8)
        case "ios": Color.adaptive(light: 0xCA8A04, dark: 0xFACC15)
        case "messages": Color.adaptive(light: 0x0D9488, dark: 0x2DD4BF)
        case "developer": Color.adaptive(light: 0x16A34A, dark: 0x4ADE80)
        case "documents": Color.adaptive(light: 0x0891B2, dark: 0x22D3EE)
        case "photos": Color.adaptive(light: 0xDB2777, dark: 0xF472B6)
        case "movies": Color.adaptive(light: 0x7C3AED, dark: 0xA78BFA)
        case "music": Color.adaptive(light: 0xD97706, dark: 0xFBBF24)
        case "caches": Color.adaptive(light: 0xEA580C, dark: 0xFB923C)
        case "trash": Color.adaptive(light: 0xDC2626, dark: 0xF87171)
        default: Color.adaptive(light: 0x64748B, dark: 0x94A3B8)
        }
    }

    static func color(forSource s: String) -> Color {
        switch s {
        case "Clean Up": color("caches")
        case "Large Files": color("apps")
        case "Duplicates": color("movies")
        case "Storage Map": color("documents")
        default: color("other")
        }
    }
}

// MARK: - Native Typography (SF Pro & SF Mono)

func uiFont(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
    .system(size: size, weight: weight, design: .default)
}

func mono(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
    .system(size: size, weight: weight, design: .monospaced)
}
