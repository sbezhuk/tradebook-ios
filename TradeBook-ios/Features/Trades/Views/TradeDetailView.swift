import SwiftUI

struct TradeDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    let trade: Trade
    let account: TradingAccount?
    let onEdit: () -> Void
    let onCloseTrade: () -> Void
    let onDelete: () async -> Void

    @State private var isConfirmingDelete = false
    @State private var isDeleting = false

    private let gridColumns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16),
    ]

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)
        let isWin = trade.pnl > 0
        let isLoss = trade.pnl < 0
        let pnlColor: Color = {
            if trade.isOpen { return Color(hex: 0xFCD34D) }
            if isWin { return palette.accent }
            if isLoss { return Color(hex: 0xFB7185) }
            return palette.secondaryText
        }()

        NavigationStack {
            ZStack {
                AuthBackgroundView()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // 1. Header Identity
                        HStack(spacing: 14) {
                            Image(systemName: trade.isLong ? "arrow.up.right" : "arrow.down.right")
                                .font(.headline.weight(.bold))
                                .foregroundStyle(trade.isLong ? palette.accent : Color(hex: 0xFB7185))
                                .frame(width: 44, height: 44)
                                .background(
                                    trade.isLong ? palette.accentSoftBackground : Color(hex: 0xF43F5E).opacity(0.15),
                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                                )

                            VStack(alignment: .leading, spacing: 5) {
                                HStack(spacing: 8) {
                                    Text(trade.symbol)
                                        .font(.title3.weight(.bold))
                                        .foregroundStyle(palette.primaryText)

                                    Text(trade.market.uppercased())
                                        .font(.caption2.monospaced().weight(.semibold))
                                        .foregroundStyle(palette.secondaryText)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(palette.glassSurfaceSubtle, in: Capsule())

                                    Text(trade.statusTitle)
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(trade.isOpen ? Color(hex: 0xFCD34D) : palette.secondaryText)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(
                                            trade.isOpen ? Color(hex: 0xFBBF24).opacity(0.15) : palette.glassSurfaceSubtle,
                                            in: Capsule()
                                        )
                                }

                                HStack(spacing: 6) {
                                    Text("\(trade.direction.uppercased()) позиція")
                                    Text("•")
                                    Text(durationText)
                                    if let account {
                                        Text("•")
                                        Circle()
                                            .fill(Color(hexString: account.color))
                                            .frame(width: 7, height: 7)
                                        Text(account.name)
                                            .lineLimit(1)
                                    }
                                }
                                .font(.caption)
                                .foregroundStyle(palette.mutedText)
                            }

                            Spacer(minLength: 0)
                        }

                        Divider().overlay(palette.divider)

                        // 2. Net PnL Result
                        VStack(alignment: .leading, spacing: 14) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Результат угоди (Net PnL)")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(palette.mutedText)

                                Text(trade.isOpen ? "Позиція відкрита" : TradeFormatters.signedCurrency(trade.pnl))
                                    .font(.system(.largeTitle, design: .rounded).weight(.bold).monospacedDigit())
                                    .foregroundStyle(pnlColor)
                            }

                            if !trade.isOpen {
                                HStack(spacing: 16) {
                                    resultMetric(
                                        title: "ROI %",
                                        value: String(format: "%+.2f%%", trade.pnlPercentage),
                                        color: pnlColor,
                                        palette: palette
                                    )

                                    if let r = trade.rMultiple {
                                        resultMetric(
                                            title: "R:R Multiple",
                                            value: String(format: "%+.2fR", r),
                                            color: r >= 0 ? palette.accent : Color(hex: 0xFB7185),
                                            palette: palette
                                        )
                                    }

                                    resultMetric(
                                        title: "Комісія",
                                        value: TradeFormatters.currency(trade.fees),
                                        color: palette.primaryText,
                                        palette: palette
                                    )

                                    if let funding = trade.funding, abs(funding) > 0.0001 {
                                        resultMetric(
                                            title: "Фандінг",
                                            value: TradeFormatters.signedCurrency(funding),
                                            color: funding >= 0 ? Color(hex: 0x34D399) : Color(hex: 0xFB7185),
                                            palette: palette
                                        )
                                    }
                                }
                            }
                        }

                        Divider().overlay(palette.divider)

                        // 3. 2x2 Execution Grid
                        LazyVGrid(columns: gridColumns, spacing: 16) {
                            executionCell(
                                title: "Ціна входу",
                                value: TradeFormatters.price(trade.entryPrice),
                                palette: palette
                            )
                            executionCell(
                                title: "Ціна виходу",
                                value: trade.exitPrice.map(TradeFormatters.price) ?? "—",
                                palette: palette
                            )
                            executionCell(
                                title: "Обʼєм позиції",
                                value: TradeFormatters.quantity(trade.quantity),
                                palette: palette
                            )

                            VStack(alignment: .leading, spacing: 4) {
                                Text("SL / TP")
                                    .font(.caption)
                                    .foregroundStyle(palette.mutedText)
                                HStack(spacing: 4) {
                                    Text(trade.stopLoss.map(TradeFormatters.price) ?? "—")
                                        .foregroundStyle(Color(hex: 0xFB7185))
                                    Text("/")
                                        .foregroundStyle(palette.mutedText)
                                    Text(trade.takeProfit.map(TradeFormatters.price) ?? "—")
                                        .foregroundStyle(palette.accent)
                                }
                                .font(.subheadline.weight(.bold).monospacedDigit())
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        Divider().overlay(palette.divider)

                        // 4. Timestamps
                        VStack(spacing: 12) {
                            HStack {
                                Label("Відкрито", systemImage: "calendar")
                                    .font(.caption)
                                    .foregroundStyle(palette.secondaryText)
                                Spacer()
                                Text(TradeDateFormatter.display(trade.entryDate))
                                    .font(.caption.weight(.semibold).monospacedDigit())
                                    .foregroundStyle(palette.primaryText)
                            }

                            if let exitDate = trade.exitDate {
                                HStack {
                                    Label("Закрито", systemImage: "clock")
                                        .font(.caption)
                                        .foregroundStyle(palette.secondaryText)
                                    Spacer()
                                    Text(TradeDateFormatter.display(exitDate))
                                        .font(.caption.weight(.semibold).monospacedDigit())
                                        .foregroundStyle(palette.primaryText)
                                }
                            }
                        }

                        Divider().overlay(palette.divider)

                        // 5. Psychology, Tags & Notes
                        VStack(alignment: .leading, spacing: 14) {
                            HStack {
                                Label("Дисципліна", systemImage: trade.followedRules ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(trade.followedRules ? palette.accent : Color(hex: 0xFB7185))

                                Spacer()

                                HStack(spacing: 3) {
                                    ForEach(1...5, id: \.self) { star in
                                        Image(systemName: star <= trade.disciplineRating ? "star.fill" : "star")
                                            .font(.caption)
                                            .foregroundStyle(star <= trade.disciplineRating ? Color(hex: 0xFBBF24) : palette.mutedText)
                                    }
                                }
                            }

                            if !trade.tagList.isEmpty {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        ForEach(trade.tagList, id: \.self) { tag in
                                            Text("#\(tag)")
                                                .font(.caption.weight(.semibold))
                                                .foregroundStyle(palette.accent)
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 5)
                                                .background(palette.accentSoftBackground, in: Capsule())
                                        }
                                    }
                                }
                            }

                            if let setup = trade.setupNotes, !setup.isEmpty {
                                noteSection(title: "Нотатки сетапу", text: setup, palette: palette)
                            }

                            if let post = trade.postTradeNotes, !post.isEmpty {
                                noteSection(title: "Аналіз після угоди", text: post, palette: palette)
                            }

                            if let urlStr = trade.chartUrl, let url = URL(string: urlStr), !urlStr.isEmpty {
                                Link(destination: url) {
                                    Label("Відкрити графік", systemImage: "arrow.up.right.square")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(palette.accent)
                                }
                            }
                        }

                        if trade.isOpen {
                            Button {
                                dismiss()
                                onCloseTrade()
                            } label: {
                                Label("Закрити угоду", systemImage: "checkmark.circle.fill")
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(palette.accentText)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(palette.accent, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            }
                            .buttonStyle(.plain)
                            .padding(.top, 4)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 20)
                }
            }
            .navigationTitle("Деталі угоди")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Закрити") {
                        dismiss()
                    }
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button("Редагувати", systemImage: "pencil") {
                        dismiss()
                        onEdit()
                    }
                    .tint(palette.accent)

                    Button("Видалити", systemImage: "trash", role: .destructive) {
                        isConfirmingDelete = true
                    }
                    .tint(palette.errorText)
                    .disabled(isDeleting)
                }
            }
            .confirmationDialog(
                "Видалити угоду?",
                isPresented: $isConfirmingDelete,
                titleVisibility: .visible
            ) {
                Button("Видалити \(trade.symbol)", role: .destructive) {
                    isDeleting = true
                    Task {
                        await onDelete()
                        isDeleting = false
                        dismiss()
                    }
                }
                Button("Скасувати", role: .cancel) {}
            }
        }
    }

    private var durationText: String {
        guard let start = TradeDateFormatter.parse(trade.entryDate),
              let end = TradeDateFormatter.parse(trade.exitDate) else {
            return "В процесі"
        }
        let seconds = Int(end.timeIntervalSince(start))
        if seconds <= 0 { return "0 хв" }
        let hours = seconds / 3600
        let mins = (seconds % 3600) / 60
        if hours >= 24 {
            let days = hours / 24
            return "\(days) дн. \(hours % 24) год."
        }
        return "\(hours) год. \(mins) хв."
    }

    private func resultMetric(
        title: String,
        value: String,
        color: Color,
        palette: TradeBookTheme.Palette
    ) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(palette.mutedText)
            Text(value)
                .font(.subheadline.weight(.bold).monospacedDigit())
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func executionCell(
        title: String,
        value: String,
        palette: TradeBookTheme.Palette
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(palette.mutedText)
            Text(value)
                .font(.subheadline.weight(.bold).monospacedDigit())
                .foregroundStyle(palette.primaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func noteSection(title: String, text: String, palette: TradeBookTheme.Palette) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.secondaryText)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
