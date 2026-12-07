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

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)
        let isPositive = trade.pnl >= 0
        let pnlColor = trade.isOpen
            ? Color(hex: 0xFBBF24)
            : (isPositive ? Color(hex: 0x34D399) : Color(hex: 0xFB7185))

        NavigationStack {
            ZStack {
                AuthBackgroundView()

                ScrollView {
                    VStack(spacing: 16) {
                        // Hero PnL Card
                        GlassPanel(cornerRadius: 24) {
                            VStack(spacing: 12) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(trade.symbol)
                                            .font(.title2.weight(.bold))
                                            .foregroundStyle(palette.primaryText)
                                        Text("\(trade.direction.uppercased()) • \(trade.marketTitle) • \(trade.statusTitle)")
                                            .font(.caption.weight(.medium))
                                            .foregroundStyle(palette.secondaryText)
                                    }

                                    Spacer()

                                    if let account {
                                        HStack(spacing: 6) {
                                            Circle()
                                                .fill(Color(hexString: account.color))
                                                .frame(width: 8, height: 8)
                                            Text(account.name)
                                                .font(.caption.weight(.semibold))
                                                .foregroundStyle(palette.primaryText)
                                        }
                                        .padding(.horizontal, 10)
                                        .padding(.vertical, 6)
                                        .background(palette.glassSurfaceSubtle, in: Capsule())
                                    }
                                }

                                Divider().overlay(palette.divider)

                                HStack(alignment: .firstTextBaseline) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Фінансовий результат")
                                            .font(.caption2)
                                            .foregroundStyle(palette.mutedText)
                                        Text(trade.isOpen ? "Позиція відкрита" : formatSignedCurrency(trade.pnl))
                                            .font(.title.weight(.bold).monospacedDigit())
                                            .foregroundStyle(pnlColor)
                                    }

                                    Spacer()

                                    if !trade.isOpen {
                                        VStack(alignment: .trailing, spacing: 2) {
                                            Text(String(format: "%+.2f%%", trade.pnlPercentage))
                                                .font(.headline.weight(.bold).monospacedDigit())
                                                .foregroundStyle(pnlColor)
                                            if let r = trade.rMultiple {
                                                Text(String(format: "%+.2fR", r))
                                                    .font(.caption.weight(.semibold).monospacedDigit())
                                                    .foregroundStyle(palette.secondaryText)
                                            }
                                        }
                                    }
                                }
                            }
                            .padding(20)
                        }

                        // Execution Metrics
                        GlassPanel(cornerRadius: 22) {
                            VStack(spacing: 12) {
                                detailRow("Ціна входу", value: formatPrice(trade.entryPrice), palette: palette)
                                detailRow("Ціна виходу", value: trade.exitPrice.map(formatPrice) ?? "—", palette: palette)
                                detailRow("Кількість", value: "\(trade.quantity)", palette: palette)
                                detailRow("Stop Loss", value: trade.stopLoss.map(formatPrice) ?? "—", palette: palette)
                                detailRow("Take Profit", value: trade.takeProfit.map(formatPrice) ?? "—", palette: palette)
                                detailRow("Комісія", value: formatCurrency(trade.fees), palette: palette)
                                if let funding = trade.funding, funding != 0 {
                                    detailRow("Фандінг", value: formatSignedCurrency(funding), palette: palette)
                                }
                                detailRow("Дата входу", value: TradeDateFormatter.display(trade.entryDate), palette: palette)
                                detailRow("Дата виходу", value: TradeDateFormatter.display(trade.exitDate), palette: palette)
                            }
                            .padding(18)
                        }

                        // Psychology & Discipline
                        GlassPanel(cornerRadius: 22) {
                            VStack(alignment: .leading, spacing: 12) {
                                HStack {
                                    Text("Дисципліна")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(palette.primaryText)
                                    Spacer()
                                    HStack(spacing: 3) {
                                        ForEach(1...5, id: \.self) { star in
                                            Image(systemName: star <= trade.disciplineRating ? "star.fill" : "star")
                                                .font(.caption)
                                                .foregroundStyle(star <= trade.disciplineRating ? Color(hex: 0xFBBF24) : palette.mutedText)
                                        }
                                    }
                                }

                                HStack {
                                    Text("Дотримання правил")
                                        .font(.caption)
                                        .foregroundStyle(palette.secondaryText)
                                    Spacer()
                                    Label(
                                        trade.followedRules ? "Так" : "Ні",
                                        systemImage: trade.followedRules ? "checkmark.circle.fill" : "xmark.circle.fill"
                                    )
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(trade.followedRules ? Color(hex: 0x34D399) : Color(hex: 0xFB7185))
                                }

                                if !trade.tagList.isEmpty {
                                    Divider().overlay(palette.divider)
                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack(spacing: 6) {
                                            ForEach(trade.tagList, id: \.self) { tag in
                                                Text("#\(tag)")
                                                    .font(.caption.weight(.medium))
                                                    .foregroundStyle(palette.accent)
                                                    .padding(.horizontal, 10)
                                                    .padding(.vertical, 4)
                                                    .background(palette.accentSoftBackground, in: Capsule())
                                            }
                                        }
                                    }
                                }

                                if let setup = trade.setupNotes, !setup.isEmpty {
                                    Divider().overlay(palette.divider)
                                    noteBlock("Нотатки сетапу", text: setup, palette: palette)
                                }

                                if let post = trade.postTradeNotes, !post.isEmpty {
                                    Divider().overlay(palette.divider)
                                    noteBlock("Аналіз після угоди", text: post, palette: palette)
                                }

                                if let urlStr = trade.chartUrl, let url = URL(string: urlStr), !urlStr.isEmpty {
                                    Divider().overlay(palette.divider)
                                    Link(destination: url) {
                                        Label("Відкрити графік", systemImage: "arrow.up.right.square")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(palette.accent)
                                    }
                                }
                            }
                            .padding(18)
                        }

                        // Action Buttons
                        VStack(spacing: 10) {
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
                                        .background(palette.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                }
                                .buttonStyle(.plain)
                            }

                            HStack(spacing: 10) {
                                Button {
                                    dismiss()
                                    onEdit()
                                } label: {
                                    Label("Редагувати", systemImage: "pencil")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(palette.primaryText)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 13)
                                        .background(palette.glassSurface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                        .overlay {
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .strokeBorder(palette.glassBorder, lineWidth: 1)
                                        }
                                }
                                .buttonStyle(.plain)

                                Button {
                                    isConfirmingDelete = true
                                } label: {
                                    Label("Видалити", systemImage: "trash")
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(palette.errorText)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 13)
                                        .background(palette.errorBackground, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                        .overlay {
                                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                                .strokeBorder(palette.errorBorder, lineWidth: 1)
                                        }
                                }
                                .buttonStyle(.plain)
                                .disabled(isDeleting)
                            }
                        }
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Деталі угоди")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") {
                        dismiss()
                    }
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

    private func detailRow(_ label: String, value: String, palette: TradeBookTheme.Palette) -> some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundStyle(palette.secondaryText)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(palette.primaryText)
        }
    }

    private func noteBlock(_ title: String, text: String, palette: TradeBookTheme.Palette) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.secondaryText)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)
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

    private func formatCurrency(_ value: Double) -> String {
        String(format: "$%.2f", value)
    }

    private func formatSignedCurrency(_ value: Double) -> String {
        let prefix = value >= 0 ? "+" : "-"
        return "\(prefix)$\(String(format: "%.2f", abs(value)))"
    }
}
