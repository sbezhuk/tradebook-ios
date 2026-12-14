import SwiftUI
import Charts

struct InsightsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(LanguageManager.self) private var languageManager

    let accountsStore: AccountsStore
    @Bindable var analyticsStore: AnalyticsStore
    @Bindable var tradesStore: TradesStore
    let onOpenAccounts: () -> Void

    private let twoColumns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16),
    ]

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)

        NavigationStack {
            ZStack {
                AuthBackgroundView()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // Filter Bar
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

                        if analyticsStore.isLoading && analyticsStore.analytics == nil {
                            ProgressView(languageManager.tr(.insightsLoading))
                                .tint(palette.accent)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 60)
                        } else if let data = analyticsStore.analytics {
                            heroMetricsSection(data, palette: palette)

                            Divider().overlay(palette.divider)

                            EquityChartView(
                                equityCurve: data.equityCurve,
                                balanceCurve: data.balanceCurve
                            )

                            Divider().overlay(palette.divider)

                            performanceGrid(data.summary, palette: palette)

                            if !data.byDirection.isEmpty {
                                Divider().overlay(palette.divider)
                                breakdownSection(
                                    title: languageManager.tr(.insightsByDirection),
                                    items: data.byDirection,
                                    palette: palette
                                )
                            }

                            if !data.byDayOfWeek.isEmpty {
                                Divider().overlay(palette.divider)
                                dayOfWeekChartSection(data.byDayOfWeek, palette: palette)
                            }

                            if !data.bySymbol.isEmpty {
                                Divider().overlay(palette.divider)
                                breakdownSection(
                                    title: languageManager.tr(.insightsTopSymbols),
                                    items: Array(data.bySymbol.prefix(6)),
                                    palette: palette
                                )
                            }

                            if !data.byTag.isEmpty {
                                Divider().overlay(palette.divider)
                                breakdownSection(
                                    title: languageManager.tr(.insightsByTags),
                                    items: Array(data.byTag.prefix(6)),
                                    palette: palette
                                )
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                }
                .refreshable {
                    await Task {
                        await analyticsStore.loadAnalytics(accountId: accountsStore.activeAccountId)
                    }.value
                }
            }
            .navigationTitle(languageManager.tr(.insightsTitle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    AccountSwitcherPill(accountsStore: accountsStore, onTap: onOpenAccounts)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    NavigationLink {
                        PsychologyView(
                            accountsStore: accountsStore,
                            analyticsStore: analyticsStore,
                            tradesStore: tradesStore
                        )
                    } label: {
                        Image(systemName: "brain.head.profile")
                    }
                    .tint(palette.accent)
                    .accessibilityLabel(languageManager.tr(.psychologyTitle))
                }
            }
        }
        .task(id: accountsStore.activeAccountId) {
            await analyticsStore.loadAnalytics(accountId: accountsStore.activeAccountId)
        }
    }

    private func heroMetricsSection(_ data: AnalyticsResponse, palette: TradeBookTheme.Palette) -> some View {
        let summary = data.summary
        let pnlColor = summary.totalPnl >= 0 ? palette.accent : Color(hex: 0xFB7185)

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(languageManager.tr(.insightsNetPnlPeriod))
                        .font(TradeTypography.label)
                        .foregroundStyle(palette.mutedText)

                    Text(TradeFormatters.signedCurrency(summary.totalPnl))
                        .font(TradeTypography.heroNumber)
                        .foregroundStyle(pnlColor)
                }

                Spacer()

                if let growth = summary.periodDepositGrowthPct {
                    Text(String(format: "%+.2f%%", growth))
                        .font(TradeTypography.numericSmall.weight(.bold))
                        .foregroundStyle(growth >= 0 ? palette.accent : Color(hex: 0xFB7185))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(
                            (growth >= 0 ? palette.accentSoftBackground : Color(hex: 0xF43F5E).opacity(0.14)),
                            in: Capsule()
                        )
                }
            }

            HStack(spacing: 16) {
                compactMetric(
                    title: languageManager.tr(.insightsBalance),
                    value: TradeFormatters.currency(data.currentBalance),
                    color: palette.primaryText,
                    palette: palette
                )
                compactMetric(
                    title: languageManager.tr(.insightsWinRate),
                    value: String(format: "%.1f%%", summary.winRate),
                    color: summary.winRate >= 50 ? palette.accent : palette.primaryText,
                    palette: palette
                )
                compactMetric(
                    title: languageManager.tr(.insightsProfitFactor),
                    value: String(format: "%.2f", summary.profitFactor),
                    color: summary.profitFactor >= 1.5 ? palette.accent : palette.primaryText,
                    palette: palette
                )
            }
        }
    }

    private func performanceGrid(_ summary: SummaryStats, palette: TradeBookTheme.Palette) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            sectionTitle(languageManager.tr(.insightsKeyMetrics), palette: palette)

            LazyVGrid(columns: twoColumns, spacing: 14) {
                statCell(
                    title: languageManager.tr(.insightsTotalTrades),
                    value: "\(summary.totalTrades)",
                    subtitle: languageManager.tr(.insightsWinLossShort, summary.winningTrades, summary.losingTrades),
                    color: palette.primaryText,
                    palette: palette
                )
                statCell(
                    title: languageManager.tr(.insightsDiscipline),
                    value: String(format: "%.0f%%", summary.ruleDisciplineRate),
                    subtitle: languageManager.tr(.insightsRuleAdherence),
                    color: summary.ruleDisciplineRate >= 80 ? palette.accent : palette.primaryText,
                    palette: palette
                )
                statCell(
                    title: languageManager.tr(.insightsAvgProfit),
                    value: TradeFormatters.signedCurrency(summary.averageWin),
                    subtitle: languageManager.tr(.insightsBestTrade, TradeFormatters.signedCurrency(summary.bestTrade)),
                    color: palette.accent,
                    palette: palette
                )
                statCell(
                    title: languageManager.tr(.insightsAvgLoss),
                    value: TradeFormatters.signedCurrency(summary.averageLoss),
                    subtitle: languageManager.tr(.insightsWorstTrade, TradeFormatters.signedCurrency(summary.worstTrade)),
                    color: Color(hex: 0xFB7185),
                    palette: palette
                )
                statCell(
                    title: languageManager.tr(.insightsWinStreak),
                    value: "\(summary.maxConsecutiveWins)",
                    subtitle: languageManager.tr(.insightsMaxStreak),
                    color: palette.primaryText,
                    palette: palette
                )
                statCell(
                    title: languageManager.tr(.insightsLossStreak),
                    value: "\(summary.maxConsecutiveLosses)",
                    subtitle: languageManager.tr(.insightsMaxStreak),
                    color: palette.primaryText,
                    palette: palette
                )
            }
        }
    }

    private func dayOfWeekChartSection(_ items: [BreakdownItem], palette: TradeBookTheme.Palette) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle(languageManager.tr(.insightsPnlByWeekday), palette: palette)

            Chart(items) { item in
                BarMark(
                    x: .value(
                        languageManager.tr(.chartAxisDay),
                        CalendarHelper.localizedWeekdayName(item.name, language: languageManager.language)
                    ),
                    y: .value(languageManager.tr(.chartAxisPnl), item.totalPnl)
                )
                .foregroundStyle(item.totalPnl >= 0 ? palette.accent : Color(hex: 0xFB7185))
                .cornerRadius(4)
            }
            .chartYAxis {
                AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { value in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                        .foregroundStyle(palette.divider)
                    AxisValueLabel {
                        if let num = value.as(Double.self) {
                            Text(TradeFormatters.signedCurrency(num))
                                .font(TradeTypography.numericCaption)
                                .foregroundStyle(palette.mutedText)
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks { value in
                    AxisValueLabel {
                        if let day = value.as(String.self) {
                            Text(day)
                                .font(TradeTypography.caption)
                                .foregroundStyle(palette.secondaryText)
                        }
                    }
                }
            }
            .frame(height: 150)
        }
    }

    private func breakdownSection(
        title: String,
        items: [BreakdownItem],
        palette: TradeBookTheme.Palette
    ) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle(title, palette: palette)

            VStack(spacing: 10) {
                ForEach(items) { item in
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.name)
                                .font(TradeTypography.bodyMedium)
                                .foregroundStyle(palette.primaryText)
                            Text(languageManager.tr(.insightsItemMeta, item.tradesCount, String(format: "%.0f%%", item.winRate)))
                                .font(TradeTypography.caption)
                                .foregroundStyle(palette.mutedText)
                        }

                        Spacer()

                        Text(TradeFormatters.signedCurrency(item.totalPnl))
                            .font(TradeTypography.numericValue)
                            .foregroundStyle(item.totalPnl >= 0 ? palette.accent : Color(hex: 0xFB7185))
                    }
                }
            }
        }
    }

    private func sectionTitle(_ title: String, palette: TradeBookTheme.Palette) -> some View {
        Text(title)
            .font(TradeTypography.sectionHeader)
            .textCase(.uppercase)
            .tracking(0.6)
            .foregroundStyle(palette.mutedText)
    }

    private func compactMetric(
        title: String,
        value: String,
        color: Color,
        palette: TradeBookTheme.Palette
    ) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(TradeTypography.caption)
                .foregroundStyle(palette.mutedText)
            Text(value)
                .font(TradeTypography.numericValue)
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func statCell(
        title: String,
        value: String,
        subtitle: String,
        color: Color,
        palette: TradeBookTheme.Palette
    ) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(TradeTypography.caption)
                .foregroundStyle(palette.mutedText)
            Text(value)
                .font(TradeTypography.numericLarge)
                .foregroundStyle(color)
            Text(subtitle)
                .font(TradeTypography.numericCaption)
                .foregroundStyle(palette.secondaryText)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
