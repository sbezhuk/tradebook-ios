import SwiftUI

struct TradeRowCard: View {
    @Environment(\.colorScheme) private var colorScheme
    let trade: Trade
    let account: TradingAccount?
    let showAccountBadge: Bool

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)
        let isWin = trade.pnl > 0
        let isLoss = trade.pnl < 0
        let pnlColor: Color = {
            if trade.isOpen { return Color(hex: 0xFBBF24) }
            if isWin { return palette.accent }
            if isLoss { return Color(hex: 0xFB7185) }
            return palette.secondaryText
        }()

        GlassPanel(cornerRadius: 16) {
            VStack(alignment: .leading, spacing: 10) {
                // Top Row: Symbol + Direction/Status | PnL + ROI%
                HStack(alignment: .top, spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(trade.symbol)
                                .font(.headline.weight(.semibold))
                                .foregroundStyle(palette.primaryText)

                            directionBadge(palette: palette)

                            if trade.isOpen {
                                Text("Відкрита")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(Color(hex: 0xFCD34D))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Color(hex: 0xFBBF24).opacity(0.15), in: Capsule())
                            } else if trade.status.uppercased() == "CANCELLED" {
                                Text("Скасована")
                                    .font(.caption2.weight(.medium))
                                    .foregroundStyle(palette.mutedText)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(palette.glassSurfaceSubtle, in: Capsule())
                            }
                        }

                        HStack(spacing: 5) {
                            Text(TradeDateFormatter.display(trade.entryDate))
                            if showAccountBadge, let account {
                                Text("•")
                                Circle()
                                    .fill(Color(hexString: account.color))
                                    .frame(width: 6, height: 6)
                                Text(account.name)
                                    .lineLimit(1)
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(palette.mutedText)
                    }

                    Spacer(minLength: 8)

                    VStack(alignment: .trailing, spacing: 2) {
                        if trade.isOpen {
                            Text("в процесі")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color(hex: 0xFCD34D))
                        } else {
                            Text(TradeFormatters.signedCurrency(trade.pnl))
                                .font(.headline.weight(.bold).monospacedDigit())
                                .foregroundStyle(pnlColor)

                            Text(String(format: "%+.2f%%", trade.pnlPercentage))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(palette.secondaryText)
                        }
                    }
                }

                // Bottom Row: Entry -> Exit | R:R mini progress bar
                HStack(alignment: .center, spacing: 8) {
                    HStack(spacing: 4) {
                        Text(TradeFormatters.price(trade.entryPrice))
                            .foregroundStyle(palette.secondaryText)
                        if let exitPrice = trade.exitPrice {
                            Image(systemName: "arrow.right")
                                .font(.caption2)
                                .foregroundStyle(palette.mutedText)
                            Text(TradeFormatters.price(exitPrice))
                                .foregroundStyle(palette.secondaryText)
                        }
                    }
                    .font(.caption.monospacedDigit())

                    Spacer()

                    if let r = trade.rMultiple {
                        rMultipleBadge(r, palette: palette)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
    }

    private func directionBadge(palette: TradeBookTheme.Palette) -> some View {
        let isLong = trade.isLong
        let fg = isLong ? palette.accent : Color(hex: 0xFB7185)
        let bg = isLong ? palette.accentSoftBackground : Color(hex: 0xF43F5E).opacity(0.15)

        return HStack(spacing: 2) {
            Image(systemName: isLong ? "arrow.up.right" : "arrow.down.right")
            Text(trade.direction.uppercased())
        }
        .font(.caption2.weight(.bold))
        .foregroundStyle(fg)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(bg, in: Capsule())
    }

    private func rMultipleBadge(_ r: Double, palette: TradeBookTheme.Palette) -> some View {
        let color: Color = r > 0 ? palette.accent : (r < 0 ? Color(hex: 0xFB7185) : palette.mutedText)
        let progress = r == 0 ? 0.0 : max(0.15, min(abs(r) / 3.0, 1.0))

        return HStack(spacing: 6) {
            Text(String(format: "%+.2fR", r))
                .font(.caption.monospacedDigit().weight(.semibold))
                .foregroundStyle(color)

            if r != 0 {
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(palette.glassSurfaceSubtle)
                        .frame(width: 34, height: 4)
                    Capsule()
                        .fill(color.opacity(r >= 2 ? 1.0 : 0.75))
                        .frame(width: 34 * progress, height: 4)
                }
            }
        }
    }
}
