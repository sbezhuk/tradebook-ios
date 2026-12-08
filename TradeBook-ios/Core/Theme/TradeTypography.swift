import SwiftUI

/// Compact, precision-focused typography tokens tailored for a trading journal app.
enum TradeTypography {
    static let pageTitle = Font.system(size: 24, weight: .bold, design: .rounded)
    static let sheetTitle = Font.system(size: 18, weight: .bold, design: .rounded)
    static let sectionHeader = Font.system(size: 11, weight: .semibold)
    static let symbol = Font.system(size: 15, weight: .semibold)
    static let body = Font.system(size: 14, weight: .regular)
    static let bodyMedium = Font.system(size: 14, weight: .medium)
    static let label = Font.system(size: 12, weight: .medium)
    static let caption = Font.system(size: 11, weight: .medium)
    static let badge = Font.system(size: 10, weight: .bold)

    // Monospaced financial figures
    static let heroNumber = Font.system(size: 28, weight: .bold, design: .monospaced)
    static let numericLarge = Font.system(size: 18, weight: .bold, design: .monospaced)
    static let numericValue = Font.system(size: 14, weight: .bold, design: .monospaced)
    static let numericSmall = Font.system(size: 12, weight: .medium, design: .monospaced)
    static let numericCaption = Font.system(size: 11, weight: .medium, design: .monospaced)
}
