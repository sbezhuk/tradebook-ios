import SwiftUI

/// Verdelo-inspired Purple Liquid Glass palette matching the TradeBook web client.
enum TradeBookTheme {
    struct Palette {
        let background: Color
        let backgroundGradientTop: Color
        let backgroundGradientMiddle: Color
        let backgroundGradientBottom: Color
        let radialGlowPrimary: Color
        let radialGlowSecondary: Color

        let glassSurface: Color
        let glassSurfaceSubtle: Color
        let glassBorder: Color
        let glassTopHighlight: Color

        let inputBackground: Color
        let inputBorder: Color
        let inputFocusedBorder: Color

        let accent: Color
        let accentText: Color
        let accentSoftBackground: Color
        let accentSoftBorder: Color

        let primaryText: Color
        let secondaryText: Color
        let mutedText: Color

        let errorBackground: Color
        let errorBorder: Color
        let errorText: Color

        let successBackground: Color
        let successBorder: Color
        let successText: Color

        let warningBackground: Color
        let warningBorder: Color
        let warningText: Color

        let divider: Color
    }

    static func palette(for colorScheme: ColorScheme) -> Palette {
        switch colorScheme {
        case .light:
            return Palette(
                background: Color(hex: 0xF6F2FF),
                backgroundGradientTop: Color(hex: 0xF6F2FF),
                backgroundGradientMiddle: Color(hex: 0xEDE6FF),
                backgroundGradientBottom: Color(hex: 0xF9F7FF),
                radialGlowPrimary: Color(hex: 0xC49BFF).opacity(0.35),
                radialGlowSecondary: Color(hex: 0xEDE6FF).opacity(0.50),
                glassSurface: Color.white.opacity(0.68),
                glassSurfaceSubtle: Color(hex: 0x7C3AED).opacity(0.05),
                glassBorder: Color(hex: 0x7C3AED).opacity(0.10),
                glassTopHighlight: Color.white.opacity(0.85),
                inputBackground: Color.white.opacity(0.58),
                inputBorder: Color(hex: 0x7C3AED).opacity(0.10),
                inputFocusedBorder: Color(hex: 0x7C3AED).opacity(0.38),
                accent: Color(hex: 0x7C3AED),
                accentText: Color.white,
                accentSoftBackground: Color(hex: 0x7C3AED).opacity(0.09),
                accentSoftBorder: Color(hex: 0x7C3AED).opacity(0.18),
                primaryText: Color(hex: 0x1E1233),
                secondaryText: Color(hex: 0x4C1D95).opacity(0.68),
                mutedText: Color(hex: 0x4C1D95).opacity(0.45),
                errorBackground: Color(hex: 0xF43F5E).opacity(0.08),
                errorBorder: Color(hex: 0xF43F5E).opacity(0.20),
                errorText: Color(hex: 0xBE123C),
                successBackground: Color(hex: 0x10B981).opacity(0.08),
                successBorder: Color(hex: 0x10B981).opacity(0.20),
                successText: Color(hex: 0x047857),
                warningBackground: Color(hex: 0xF59E0B).opacity(0.14),
                warningBorder: Color(hex: 0xD97706).opacity(0.28),
                warningText: Color(hex: 0xB45309),
                divider: Color(hex: 0x7C3AED).opacity(0.08)
            )
        case .dark:
            fallthrough
        @unknown default:
            return Palette(
                background: Color(hex: 0x090611),
                backgroundGradientTop: Color(hex: 0x090611),
                backgroundGradientMiddle: Color(hex: 0x0D0819),
                backgroundGradientBottom: Color(hex: 0x090611),
                radialGlowPrimary: Color(hex: 0x9333EA).opacity(0.18),
                radialGlowSecondary: Color(hex: 0x4F46E5).opacity(0.09),
                glassSurface: Color(hex: 0x140D22).opacity(0.72),
                glassSurfaceSubtle: Color.white.opacity(0.03),
                glassBorder: Color(hex: 0xD8B4FE).opacity(0.10),
                glassTopHighlight: Color.white.opacity(0.07),
                inputBackground: Color.white.opacity(0.045),
                inputBorder: Color(hex: 0xD8B4FE).opacity(0.11),
                inputFocusedBorder: Color(hex: 0xC49BFF).opacity(0.65),
                accent: Color(hex: 0xC49BFF),
                accentText: Color(hex: 0x110820),
                accentSoftBackground: Color(hex: 0xC49BFF).opacity(0.15),
                accentSoftBorder: Color(hex: 0xC49BFF).opacity(0.30),
                primaryText: Color(hex: 0xF3EFFB),
                secondaryText: Color(hex: 0xE9D5FF).opacity(0.68),
                mutedText: Color(hex: 0xE9D5FF).opacity(0.42),
                errorBackground: Color(hex: 0xF43F5E).opacity(0.12),
                errorBorder: Color(hex: 0xF43F5E).opacity(0.28),
                errorText: Color(hex: 0xFDA4AF),
                successBackground: Color(hex: 0x10B981).opacity(0.12),
                successBorder: Color(hex: 0x10B981).opacity(0.28),
                successText: Color(hex: 0x6EE7B7),
                warningBackground: Color(hex: 0xFBBF24).opacity(0.15),
                warningBorder: Color(hex: 0xFBBF24).opacity(0.30),
                warningText: Color(hex: 0xFCD34D),
                divider: Color.white.opacity(0.08)
            )
        }
    }
}

extension Color {
    init(hex: UInt, alpha: Double = 1.0) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: alpha
        )
    }

    init(hexString: String, fallback: Color = Color(hex: 0xC49BFF)) {
        let cleaned = hexString.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        guard cleaned.count == 6, let value = UInt(cleaned, radix: 16) else {
            self = fallback
            return
        }
        self.init(hex: value)
    }
}
