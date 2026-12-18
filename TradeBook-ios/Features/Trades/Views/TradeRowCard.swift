import SwiftUI

struct TradeRowCard: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(LanguageManager.self) private var languageManager
    let trade: Trade
    let account: TradingAccount?
    let showAccountBadge: Bool

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)
        let isWin = trade.pnl > 0
        let isLoss = trade.pnl < 0
        let pnlColor: Color = {
            if trade.isOpen { return palette.warningText }
            if trade.isPlanned { return palette.accent }
            if isWin { return palette.accent }
            if isLoss { return Color(hex: 0xFB7185) }
            return palette.secondaryText
        }()

        VStack(alignment: .leading, spacing: 8) {
            // Top Row: Symbol + Direction/Status | PnL + ROI%
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(trade.symbol)
                            .font(TradeTypography.symbol)
                            .foregroundStyle(palette.primaryText)

                        directionBadge(palette: palette)

                        if trade.isOpen {
                            Text(languageManager.tr(.tradeStatusOpen))
                                .font(TradeTypography.badge)
                                .foregroundStyle(palette.warningText)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(palette.warningBackground, in: Capsule())
                        } else if trade.isPlanned {
                            Text(languageManager.tr(.tradeStatusPlanned))
                                .font(TradeTypography.badge)
                                .foregroundStyle(palette.accent)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(palette.accentSoftBackground, in: Capsule())
                        } else if trade.status.uppercased() == "CANCELLED" {
                            Text(languageManager.tr(.tradeStatusCancelled))
                                .font(TradeTypography.badge)
                                .foregroundStyle(palette.mutedText)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(palette.glassSurfaceSubtle, in: Capsule())
                        }
                    }

                    HStack(spacing: 5) {
                        Text(TradeDateFormatter.display(trade.entryDate, locale: languageManager.locale))
                        if showAccountBadge, let account {
                            Text("•")
                            Circle()
                                .fill(Color(hexString: account.color))
                                .frame(width: 6, height: 6)
                            Text(account.name)
                                .lineLimit(1)
                        }
                    }
                    .font(TradeTypography.caption)
                    .foregroundStyle(palette.mutedText)
                }

                Spacer(minLength: 8)

                VStack(alignment: .trailing, spacing: 2) {
                    if trade.isOpen {
                        Text(languageManager.tr(.tradesRowInProgress))
                            .font(TradeTypography.numericSmall)
                            .foregroundStyle(palette.warningText)
                    } else if trade.isPlanned {
                        Text(languageManager.tr(.tradesRowLimitOrder))
                            .font(TradeTypography.numericSmall)
                            .foregroundStyle(palette.accent)
                    } else {
                        Text(TradeFormatters.signedCurrency(trade.pnl))
                            .font(TradeTypography.numericValue)
                            .foregroundStyle(pnlColor)

                        Text(String(format: "%+.2f%%", trade.pnlPercentage))
                            .font(TradeTypography.numericCaption)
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
                            .font(.system(size: 10))
                            .foregroundStyle(palette.mutedText)
                        Text(TradeFormatters.price(exitPrice))
                            .foregroundStyle(palette.secondaryText)
                    }
                }
                .font(TradeTypography.numericSmall)

                Spacer()

                if let r = trade.rMultiple {
                    rMultipleBadge(r, palette: palette)
                } else {
                    rMultiplePlaceholder(palette: palette)
                }
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .contentShape(Rectangle())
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

    private func rMultiplePlaceholder(palette: TradeBookTheme.Palette) -> some View {
        HStack(spacing: 6) {
            Text("— R")
                .font(.caption.monospacedDigit().weight(.medium))
                .foregroundStyle(palette.mutedText)

            Capsule()
                .fill(palette.glassSurfaceSubtle)
                .frame(width: 34, height: 4)
        }
    }
}
