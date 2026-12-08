import SwiftUI

struct OverviewView: View {
    @Environment(\.colorScheme) private var colorScheme

    let accountsStore: AccountsStore
    @Bindable var analyticsStore: AnalyticsStore
    @Bindable var tradesStore: TradesStore
    let onOpenAccounts: () -> Void
    let onSeeAllTrades: () -> Void

    @State private var selectedTrade: Trade?
    @State private var isCreatingTrade = false
    @State private var editingTrade: Trade?
    @State private var closingTrade: Trade?

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)
        let accountMap = Dictionary(uniqueKeysWithValues: accountsStore.accounts.map { ($0.id, $0) })

        NavigationStack {
            ZStack {
                AuthBackgroundView()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        HStack {
                            MonthPickerMenu(
                                analyticsStore: analyticsStore,
                                accountId: accountsStore.activeAccountId
                            )
                            Spacer()
                        }

                        if let error = analyticsStore.errorMessage {
                            StatusBanner(kind: .error, message: error)
                        }

                        if let data = analyticsStore.analytics {
                            portfolioHero(data, palette: palette)

                            Divider().overlay(palette.divider)

                            EquityChartView(
                                equityCurve: data.equityCurve,
                                balanceCurve: data.balanceCurve
                            )

                            if !data.availableMonths.isEmpty {
                                Divider().overlay(palette.divider)
                                monthlySummarySection(data.availableMonths, palette: palette)
                            }
                        } else if analyticsStore.isLoading {
                            ProgressView("Завантаження огляду...")
                                .tint(palette.accent)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 48)
                        }

                        Divider().overlay(palette.divider)

                        recentTradesSection(accountMap: accountMap, palette: palette)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                }
                .refreshable {
                    await reloadAll()
                }
            }
            .navigationTitle("Огляд")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    AccountSwitcherPill(accountsStore: accountsStore, onTap: onOpenAccounts)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Нова угода", systemImage: "plus") {
                        isCreatingTrade = true
                    }
                    .tint(palette.accent)
                }
            }
        }
        .task(id: accountsStore.activeAccountId) {
            await reloadAll()
        }
        .sheet(item: $selectedTrade) { trade in
            let account = trade.accountId.flatMap { accountMap[$0] }
            TradeDetailView(
                trade: trade,
                account: account,
                onEdit: { editingTrade = trade },
                onCloseTrade: { closingTrade = trade },
                onDelete: {
                    try? await tradesStore.deleteTrade(id: trade.id)
                    await reloadAll()
                    await accountsStore.loadAccounts()
                }
            )
        }
        .sheet(isPresented: $isCreatingTrade) {
            TradeFormSheet(
                accountsStore: accountsStore,
                tradesStore: tradesStore,
                onSaved: {
                    await reloadAll()
                    await accountsStore.loadAccounts()
                }
            )
        }
        .sheet(item: $editingTrade) { trade in
            TradeFormSheet(
                accountsStore: accountsStore,
                tradesStore: tradesStore,
                editingTrade: trade,
                closeMode: false,
                onSaved: {
                    await reloadAll()
                    await accountsStore.loadAccounts()
                }
            )
        }
        .sheet(item: $closingTrade) { trade in
            TradeFormSheet(
                accountsStore: accountsStore,
                tradesStore: tradesStore,
                editingTrade: trade,
                closeMode: true,
                onSaved: {
                    await reloadAll()
                    await accountsStore.loadAccounts()
                }
            )
        }
    }

    private func portfolioHero(_ data: AnalyticsResponse, palette: TradeBookTheme.Palette) -> some View {
        let overallColor = data.overallTotalPnl >= 0 ? palette.accent : Color(hex: 0xFB7185)

        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(accountsStore.activeAccount?.name ?? "Загальний баланс (всі рахунки)")
                    .font(TradeTypography.label)
                    .foregroundStyle(palette.mutedText)

                Text(TradeFormatters.currency(data.currentBalance))
                    .font(TradeTypography.heroNumber)
                    .foregroundStyle(palette.primaryText)
            }

            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Загальний PnL")
                        .font(TradeTypography.caption)
                        .foregroundStyle(palette.mutedText)
                    Text(TradeFormatters.signedCurrency(data.overallTotalPnl))
                        .font(TradeTypography.numericValue)
                        .foregroundStyle(overallColor)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Депозити")
                        .font(TradeTypography.caption)
                        .foregroundStyle(palette.mutedText)
                    Text(TradeFormatters.currency(data.totalDeposits))
                        .font(TradeTypography.numericValue)
                        .foregroundStyle(palette.primaryText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: 2) {
                    Text("Відкриті")
                        .font(TradeTypography.caption)
                        .foregroundStyle(palette.mutedText)
                    Text("\(data.summary.openTrades)")
                        .font(TradeTypography.numericValue)
                        .foregroundStyle(data.summary.openTrades > 0 ? Color(hex: 0xFCD34D) : palette.primaryText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func monthlySummarySection(
        _ months: [MonthlySummaryItem],
        palette: TradeBookTheme.Palette
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Помісячна статистика")
                .font(TradeTypography.sectionHeader)
                .textCase(.uppercase)
                .tracking(0.6)
                .foregroundStyle(palette.mutedText)

            VStack(spacing: 10) {
                ForEach(months.prefix(6)) { item in
                    Button {
                        Task {
                            await analyticsStore.selectMonth(item.month, accountId: accountsStore.activeAccountId)
                        }
                    } label: {
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.label)
                                    .font(TradeTypography.bodyMedium)
                                    .foregroundStyle(palette.primaryText)
                                Text("\(item.tradesCount) угод • WR \(String(format: "%.0f%%", item.winRate))")
                                    .font(TradeTypography.caption)
                                    .foregroundStyle(palette.mutedText)
                            }

                            Spacer()

                            VStack(alignment: .trailing, spacing: 2) {
                                Text(TradeFormatters.signedCurrency(item.totalPnl))
                                    .font(TradeTypography.numericValue)
                                    .foregroundStyle(item.totalPnl >= 0 ? palette.accent : Color(hex: 0xFB7185))
                                if let growth = item.depositGrowthPct {
                                    Text(String(format: "%+.1f%%", growth))
                                        .font(TradeTypography.numericCaption)
                                        .foregroundStyle(palette.mutedText)
                                }
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func recentTradesSection(
        accountMap: [Int: TradingAccount],
        palette: TradeBookTheme.Palette
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Останні угоди")
                    .font(TradeTypography.sectionHeader)
                    .textCase(.uppercase)
                    .tracking(0.6)
                    .foregroundStyle(palette.mutedText)

                Spacer()

                Button("Усі угоди", action: onSeeAllTrades)
                    .font(TradeTypography.label.weight(.semibold))
                    .foregroundStyle(palette.accent)
                    .buttonStyle(.plain)
            }

            if tradesStore.trades.isEmpty {
                Text("Немає угод для відображення")
                    .font(TradeTypography.label)
                    .foregroundStyle(palette.mutedText)
                    .padding(.vertical, 12)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(tradesStore.trades.prefix(5).enumerated()), id: \.element.id) { index, trade in
                        let account = trade.accountId.flatMap { accountMap[$0] }
                        Button {
                            selectedTrade = trade
                        } label: {
                            TradeRowCard(
                                trade: trade,
                                account: account,
                                showAccountBadge: accountsStore.accounts.count > 1
                            )
                            .padding(.horizontal, -16)
                        }
                        .buttonStyle(.plain)

                        if index < min(tradesStore.trades.count, 5) - 1 {
                            Divider().overlay(palette.divider)
                        }
                    }
                }
            }
        }
    }

    private func reloadAll() async {
        async let analyticsTask: () = analyticsStore.loadAnalytics(accountId: accountsStore.activeAccountId)
        async let tradesTask: () = tradesStore.loadTrades(accountId: accountsStore.activeAccountId)
        _ = await (analyticsTask, tradesTask)
    }
}
