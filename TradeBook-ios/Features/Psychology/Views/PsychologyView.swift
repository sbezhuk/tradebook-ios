import SwiftUI

struct PsychologyView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(LanguageManager.self) private var languageManager

    let accountsStore: AccountsStore
    @Bindable var analyticsStore: AnalyticsStore
    @Bindable var tradesStore: TradesStore

    @State private var filter: PsychologyFilter = .all
    @State private var selectedTrade: Trade?
    @State private var editingTrade: Trade?
    @State private var closingTrade: Trade?

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)
        let summary = PsychologySummary.compute(
            from: tradesStore.trades,
            summaryStats: analyticsStore.analytics?.summary
        )
        let notedTrades = PsychologySummary.tradesWithNotes(from: tradesStore.trades, filter: filter)
        let accountMap = Dictionary(uniqueKeysWithValues: accountsStore.accounts.map { ($0.id, $0) })

        ZStack {
            AuthBackgroundView()

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // 1. Summary Metrics
                    summarySection(summary, palette: palette)

                    Divider().overlay(palette.divider)

                    // 2. Retrospective Feed
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            Text(languageManager.tr(.psychologyNotesHeader, notedTrades.count))
                                .font(TradeTypography.sectionHeader)
                                .textCase(.uppercase)
                                .tracking(0.6)
                                .foregroundStyle(palette.mutedText)
                            Spacer()
                        }

                        GlassSegmentedPicker(
                            options: PsychologyFilter.allCases,
                            selection: $filter
                        ) { languageManager.tr($0.titleKey) }

                        if notedTrades.isEmpty {
                            emptyNotesState(palette: palette)
                        } else {
                            VStack(spacing: 0) {
                                ForEach(Array(notedTrades.enumerated()), id: \.element.id) { index, trade in
                                    Button {
                                        selectedTrade = trade
                                    } label: {
                                        noteRow(trade, palette: palette)
                                    }
                                    .buttonStyle(.plain)

                                    if index < notedTrades.count - 1 {
                                        Divider().overlay(palette.divider)
                                    }
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            .refreshable {
                await Task {
                    await reloadData()
                }.value
            }
        }
        .navigationTitle(languageManager.tr(.psychologyTitle))
        .navigationBarTitleDisplayMode(.inline)
        .task(id: accountsStore.activeAccountId) {
            if tradesStore.trades.isEmpty {
                await reloadData()
            }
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
                    await reloadData()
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
                    await reloadData()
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
                    await reloadData()
                    await accountsStore.loadAccounts()
                }
            )
        }
    }

    private func summarySection(_ summary: PsychologySummary, palette: TradeBookTheme.Palette) -> some View {
        let rateProgress = max(0, min(summary.disciplineRate / 100.0, 1.0))

        return VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(languageManager.tr(.psychologyRuleAdherence))
                        .font(TradeTypography.label)
                        .foregroundStyle(palette.mutedText)

                    Text(String(format: "%.0f%%", summary.disciplineRate))
                        .font(TradeTypography.heroNumber)
                        .foregroundStyle(summary.disciplineRate >= 80 ? palette.accent : palette.primaryText)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 3) {
                    Text(languageManager.tr(.psychologySelfRating))
                        .font(TradeTypography.caption)
                        .foregroundStyle(palette.mutedText)
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(palette.warningText)
                        Text(String(format: "%.1f / 5.0", summary.averageRating))
                            .font(TradeTypography.numericValue)
                            .foregroundStyle(palette.primaryText)
                    }
                }
            }

            // Discipline progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(palette.glassSurfaceSubtle)
                    Capsule()
                        .fill(summary.disciplineRate >= 80 ? palette.accent : Color(hex: 0xFB7185))
                        .frame(width: geo.size.width * rateProgress)
                }
            }
            .frame(height: 5)

            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(languageManager.tr(.psychologyFollowedPnl))
                        .font(TradeTypography.caption)
                        .foregroundStyle(palette.mutedText)
                    Text(TradeFormatters.signedCurrency(summary.followedPnl))
                        .font(TradeTypography.numericValue)
                        .foregroundStyle(summary.followedPnl >= 0 ? palette.accent : Color(hex: 0xFB7185))
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: 2) {
                    Text(languageManager.tr(.psychologyBrokenPnl))
                        .font(TradeTypography.caption)
                        .foregroundStyle(palette.mutedText)
                    Text(TradeFormatters.signedCurrency(summary.brokenPnl))
                        .font(TradeTypography.numericValue)
                        .foregroundStyle(summary.brokenPnl < 0 ? Color(hex: 0xFB7185) : palette.primaryText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: 2) {
                    Text(languageManager.tr(.psychologyViolationsCount))
                        .font(TradeTypography.caption)
                        .foregroundStyle(palette.mutedText)
                    Text("\(summary.brokenTradesCount)")
                        .font(TradeTypography.numericValue)
                        .foregroundStyle(summary.brokenTradesCount > 0 ? Color(hex: 0xFB7185) : palette.primaryText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func noteRow(_ trade: Trade, palette: TradeBookTheme.Palette) -> some View {
        let isLong = trade.isLong
        let rating = max(1, min(5, trade.disciplineRating))
        let setup = trade.setupNotes?.trimmingCharacters(in: .whitespacesAndNewlines)
        let post = trade.postTradeNotes?.trimmingCharacters(in: .whitespacesAndNewlines)
        let pnlColor: Color = {
            if trade.isOpen { return palette.warningText }
            if trade.isPlanned { return palette.accent }
            if trade.pnl > 0 { return palette.accent }
            if trade.pnl < 0 { return Color(hex: 0xFB7185) }
            return palette.secondaryText
        }()

        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: isLong ? "arrow.up.right" : "arrow.down.right")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(isLong ? palette.accent : Color(hex: 0xFB7185))
                    .frame(width: 28, height: 28)
                    .background(
                        isLong ? palette.accentSoftBackground : Color(hex: 0xF43F5E).opacity(0.14),
                        in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                    )

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(trade.symbol)
                            .font(TradeTypography.symbol)
                            .foregroundStyle(palette.primaryText)

                        Text(languageManager.tr(trade.followedRules ? .psychologyFilterFollowed : .psychologyFilterBroken))
                            .font(TradeTypography.badge)
                            .foregroundStyle(trade.followedRules ? palette.accent : Color(hex: 0xFB7185))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(
                                trade.followedRules ? palette.accentSoftBackground : Color(hex: 0xF43F5E).opacity(0.14),
                                in: Capsule()
                            )
                    }

                    Text(TradeDateFormatter.display(trade.entryDate, locale: languageManager.locale))
                        .font(TradeTypography.caption)
                        .foregroundStyle(palette.mutedText)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 3) {
                    Text(
                        trade.isOpen
                            ? languageManager.tr(.tradeStatusOpen)
                            : (trade.isPlanned ? languageManager.tr(.tradeStatusPlanned) : TradeFormatters.signedCurrency(trade.pnl))
                    )
                        .font(TradeTypography.numericSmall.weight(.bold))
                        .foregroundStyle(pnlColor)

                    HStack(spacing: 2) {
                        ForEach(1...5, id: \.self) { star in
                            Image(systemName: star <= rating ? "star.fill" : "star")
                                .font(.system(size: 9))
                                .foregroundStyle(star <= rating ? palette.warningText : palette.mutedText.opacity(0.4))
                        }
                    }
                }
            }

            if let setup, !setup.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text(languageManager.tr(.psychologySetupLabel))
                        .font(TradeTypography.badge)
                        .tracking(0.5)
                        .foregroundStyle(palette.mutedText)
                    Text(setup)
                        .font(TradeTypography.body)
                        .foregroundStyle(palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.top, 2)
            }

            if let post, !post.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text(languageManager.tr(.psychologyConclusionLabel))
                        .font(TradeTypography.badge)
                        .tracking(0.5)
                        .foregroundStyle(palette.accent)
                    Text(post)
                        .font(TradeTypography.body)
                        .foregroundStyle(palette.primaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.top, 2)
            }
        }
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }

    private func emptyNotesState(palette: TradeBookTheme.Palette) -> some View {
        VStack(spacing: 8) {
            Image(systemName: "brain.head.profile")
                .font(.title2)
                .foregroundStyle(palette.accent)
            Text(languageManager.tr(.psychologyEmptyTitle))
                .font(TradeTypography.bodyMedium)
                .foregroundStyle(palette.primaryText)
            Text(languageManager.tr(.psychologyEmptySubtitle))
                .font(TradeTypography.caption)
                .foregroundStyle(palette.mutedText)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 32)
    }

    private func reloadData() async {
        async let analyticsTask: () = analyticsStore.loadAnalytics(accountId: accountsStore.activeAccountId)
        async let tradesTask: () = tradesStore.loadTrades(accountId: accountsStore.activeAccountId)
        _ = await (analyticsTask, tradesTask)
    }
}
