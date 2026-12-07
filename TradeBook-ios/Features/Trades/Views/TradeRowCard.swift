import SwiftUI

struct TradeRowCard: View {
    @Environment(\.colorScheme) private var colorScheme
    let trade: Trade
    let account: TradingAccount?

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)
        let isPositive = trade.pnl >= 0
        let pnlColor = trade.isOpen
            ? palette.secondaryText
            : (isPositive ? Color(hex: 0x34D399) : Color(hex: 0xFB7185))

        GlassPanel(cornerRadius: 20) {
            VStack(spacing: 12) {
                HStack(alignment: .top, spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            Text(trade.symbol)
                                .font(.headline.weight(.bold))
                                .foregroundStyle(palette.primaryText)

                            directionBadge(palette: palette)
                            statusBadge(palette: palette)
                        }

                        HStack(spacing: 6) {
                            if let account {
                                HStack(spacing: 4) {
                                    Circle()
                                        .fill(Color(hexString: account.color))
                                        .frame(width: 7, height: 7)
                                    Text(account.name)
                                }
                                Text("•")
                            }
                            Text(trade.marketTitle)
                            Text("•")
                            Text(TradeDateFormatter.display(trade.entryDate))
                        }
                        .font(.caption2)
                        .foregroundStyle(palette.mutedText)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 3) {
                        if trade.isOpen {
                            Text("Відкрита")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color(hex: 0xFBBF24))
                        } else {
                            Text(formatSignedCurrency(trade.pnl))
                                .font(.subheadline.weight(.bold).monospacedDigit())
                                .foregroundStyle(pnlColor)

                            Text(String(format: "%+.2f%%", trade.pnlPercentage))
                                .font(.caption2.weight(.semibold).monospacedDigit())
                                .foregroundStyle(pnlColor.opacity(0.85))
                        }
                    }
                }

                Divider().overlay(palette.divider)

                HStack(spacing: 12) {
                    priceMetric(label: "Вхід", value: formatPrice(trade.entryPrice), palette: palette)

                    if let exitPrice = trade.exitPrice {
                        priceMetric(label: "Вихід", value: formatPrice(exitPrice), palette: palette)
                    }

                    priceMetric(label: "Обʼєм", value: formatQuantity(trade.quantity), palette: palette)

                    Spacer()

                    if let rMultiple = trade.rMultiple {
                        Text(String(format: "%+.2fR", rMultiple))
                            .font(.caption2.weight(.bold).monospacedDigit())
                            .foregroundStyle(rMultiple >= 0 ? Color(hex: 0x34D399) : Color(hex: 0xFB7185))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(palette.glassSurfaceSubtle, in: Capsule())
                    }
                }

                if !trade.tagList.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(trade.tagList, id: \.self) { tag in
                                Text("#\(tag)")
                                    .font(.caption2.weight(.medium))
                                    .foregroundStyle(palette.accent)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(palette.accentSoftBackground, in: Capsule())
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
    }

    private func directionBadge(palette: TradeBookTheme.Palette) -> some View {
        let color = trade.isLong ? Color(hex: 0x10B981) : Color(hex: 0xF43F5E)
        return HStack(spacing: 3) {
            Image(systemName: trade.isLong ? "arrow.up.right" : "arrow.down.right")
            Text(trade.direction.uppercased())
        }
        .font(.caption2.weight(.bold))
        .foregroundStyle(color)
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(color.opacity(0.14), in: Capsule())
    }

    @ViewBuilder
    private func statusBadge(palette: TradeBookTheme.Palette) -> some View {
        if trade.isOpen {
            Text("OPEN")
                .font(.caption2.weight(.bold))
                .foregroundStyle(Color(hex: 0xFBBF24))
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(Color(hex: 0xFBBF24).opacity(0.14), in: Capsule())
        } else if trade.status.uppercased() == "CANCELLED" {
            Text("CANCELLED")
                .font(.caption2.weight(.bold))
                .foregroundStyle(palette.mutedText)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(palette.glassSurfaceSubtle, in: Capsule())
        }
    }

    private func priceMetric(label: String, value: String, palette: TradeBookTheme.Palette) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(palette.mutedText)
            Text(value)
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(palette.primaryText)
        }
    }

    private func formatPrice(_ value: Double) -> String {
        if abs(value) >= 1000 {
            return String(format: "$%.2f", value)
        } else if abs(value) >= 1 {
            return String(format: "$%.4f", value)
        }
        return String(format: "$%.6f", value)
    }

    private func formatQuantity(_ value: Double) -> String {
        if value == value.rounded() {
            return String(format: "%.0f", value)
        }
        return String(format: "%.4f", value)
    }

    private func formatSignedCurrency(_ value: Double) -> String {
        let prefix = value >= 0 ? "+" : "-"
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        formatter.currencySymbol = "$"
        formatter.minimumFractionDigits = 2
        formatter.maximumFractionDigits = 2
        let formatted = formatter.string(from: NSNumber(value: abs(value))) ?? String(format: "$%.2f", abs(value))
        return "\(prefix)\(formatted)"
    }
}
