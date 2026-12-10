import SwiftUI

struct PnlCalendarView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(LanguageManager.self) private var languageManager

    let accountsStore: AccountsStore
    @Bindable var analyticsStore: AnalyticsStore
    @Bindable var tradesStore: TradesStore
    let onOpenAccounts: () -> Void

    @State private var currentYear: Int
    @State private var currentMonth: Int
    @State private var selectedDateKey: String?
    @State private var selectedTrade: Trade?
    @State private var editingTrade: Trade?
    @State private var closingTrade: Trade?

    private let calendarColumns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

    init(
        accountsStore: AccountsStore,
        analyticsStore: AnalyticsStore,
        tradesStore: TradesStore,
        onOpenAccounts: @escaping () -> Void
    ) {
        self.accountsStore = accountsStore
        self.analyticsStore = analyticsStore
        self.tradesStore = tradesStore
        self.onOpenAccounts = onOpenAccounts

        let initialKey = analyticsStore.selectedMonth
            ?? analyticsStore.analytics?.selectedMonth
            ?? analyticsStore.analytics?.availableMonths.first?.month
        if let initialKey, let parsed = CalendarHelper.parseMonthKey(initialKey) {
            _currentYear = State(initialValue: parsed.year)
            _currentMonth = State(initialValue: parsed.month)
        } else {
            let comps = Calendar.current.dateComponents([.year, .month], from: Date())
            _currentYear = State(initialValue: comps.year ?? 2026)
            _currentMonth = State(initialValue: comps.month ?? 1)
        }
    }

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)
        let statsByDate = buildDailyStatsMap()
        let slots = CalendarHelper.buildGrid(year: currentYear, month: currentMonth, statsByDate: statsByDate)
        let monthPrefix = CalendarHelper.monthKey(year: currentYear, month: currentMonth)
        let monthDays = statsByDate.values.filter { $0.dateKey.hasPrefix(monthPrefix) }
        let accountMap = Dictionary(uniqueKeysWithValues: accountsStore.accounts.map { ($0.id, $0) })

        NavigationStack {
            ZStack {
                AuthBackgroundView()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        // 1. Month Navigation Header
                        HStack(spacing: 10) {
                            Button(languageManager.tr(.calendarPrevMonth), systemImage: "chevron.left") {
                                shiftMonth(by: -1)
                            }
                            .labelStyle(.iconOnly)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(palette.primaryText)
                            .frame(width: 34, height: 34)
                            .background(palette.inputBackground, in: Circle())
                            .overlay {
                                Circle().strokeBorder(palette.inputBorder, lineWidth: 1)
                            }
                            .buttonStyle(.plain)

                            Text(CalendarHelper.monthTitle(year: currentYear, month: currentMonth, language: languageManager.language))
                                .font(TradeTypography.sheetTitle)
                                .foregroundStyle(palette.primaryText)

                            Button(languageManager.tr(.calendarNextMonth), systemImage: "chevron.right") {
                                shiftMonth(by: 1)
                            }
                            .labelStyle(.iconOnly)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(palette.primaryText)
                            .frame(width: 34, height: 34)
                            .background(palette.inputBackground, in: Circle())
                            .overlay {
                                Circle().strokeBorder(palette.inputBorder, lineWidth: 1)
                            }
                            .buttonStyle(.plain)

                            Spacer()

                            Button(languageManager.tr(.commonToday)) {
                                jumpToToday()
                            }
                            .font(TradeTypography.label.weight(.semibold))
                            .foregroundStyle(palette.accent)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(palette.accentSoftBackground, in: Capsule())
                            .buttonStyle(.plain)
                        }

                        // 2. Month Summary Strip
                        monthSummaryStrip(monthDays: monthDays, palette: palette)

                        Divider().overlay(palette.divider)

                        // 3. Weekday Headers + 7-column Grid
                        VStack(spacing: 8) {
                            LazyVGrid(columns: calendarColumns, spacing: 6) {
                                ForEach(CalendarHelper.weekdayHeaderKeys, id: \.self) { dayKey in
                                    Text(languageManager.tr(dayKey))
                                        .font(TradeTypography.caption)
                                        .foregroundStyle(palette.mutedText)
                                        .frame(maxWidth: .infinity)
                                }
                            }

                            LazyVGrid(columns: calendarColumns, spacing: 6) {
                                ForEach(slots) { slot in
                                    calendarCell(slot, palette: palette)
                                }
                            }
                        }

                        Divider().overlay(palette.divider)

                        // 4. Selected Day Details & Trades
                        selectedDaySection(
                            statsByDate: statsByDate,
                            accountMap: accountMap,
                            palette: palette
                        )
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 16)
                }
                .refreshable {
                    await reloadData()
                }
            }
            .navigationTitle(languageManager.tr(.calendarTitle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    AccountSwitcherPill(accountsStore: accountsStore, onTap: onOpenAccounts)
                }
            }
        }
        .task(id: accountsStore.activeAccountId) {
            await reloadData()
        }
        .onChange(of: analyticsStore.selectedMonth) { _, newValue in
            if let newValue, let parsed = CalendarHelper.parseMonthKey(newValue) {
                currentYear = parsed.year
                currentMonth = parsed.month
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

    private func monthSummaryStrip(monthDays: [CalendarDayStats], palette: TradeBookTheme.Palette) -> some View {
        let totalPnl = monthDays.reduce(0) { $0 + $1.pnl }
        let totalTrades = monthDays.reduce(0) { $0 + $1.tradesCount }
        let winDays = monthDays.filter { $0.pnl > 0 }.count
        let lossDays = monthDays.filter { $0.pnl < 0 }.count
        let pnlColor = totalPnl >= 0 ? palette.accent : Color(hex: 0xFB7185)

        return HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(languageManager.tr(.calendarMonthlyPnl))
                    .font(TradeTypography.caption)
                    .foregroundStyle(palette.mutedText)
                Text(TradeFormatters.signedCurrency(totalPnl))
                    .font(TradeTypography.numericLarge)
                    .foregroundStyle(pnlColor)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .leading, spacing: 2) {
                Text(languageManager.tr(.calendarDaysWl))
                    .font(TradeTypography.caption)
                    .foregroundStyle(palette.mutedText)
                Text("\(winDays) / \(lossDays)")
                    .font(TradeTypography.numericValue)
                    .foregroundStyle(palette.primaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .leading, spacing: 2) {
                Text(languageManager.tr(.calendarTradesLabel))
                    .font(TradeTypography.caption)
                    .foregroundStyle(palette.mutedText)
                Text("\(totalTrades)")
                    .font(TradeTypography.numericValue)
                    .foregroundStyle(palette.primaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private func calendarCell(_ slot: CalendarDaySlot, palette: TradeBookTheme.Palette) -> some View {
        if let dayNumber = slot.dayNumber, let dateKey = slot.dateKey {
            let stats = slot.stats
            let isSelected = selectedDateKey == dateKey
            let hasTrades = (stats?.tradesCount ?? 0) > 0
            let isWin = (stats?.pnl ?? 0) > 0
            let isLoss = (stats?.pnl ?? 0) < 0

            let cellBg: Color = {
                if !hasTrades { return palette.inputBackground.opacity(0.45) }
                if isWin { return palette.accentSoftBackground }
                if isLoss { return Color(hex: 0xF43F5E).opacity(0.12) }
                return palette.inputBackground
            }()

            let borderColor: Color = {
                if isSelected { return palette.accent }
                if slot.isToday { return palette.accent.opacity(0.55) }
                if hasTrades {
                    return isWin ? palette.accentSoftBorder : Color(hex: 0xF43F5E).opacity(0.22)
                }
                return palette.inputBorder.opacity(0.5)
            }()

            Button {
                withAnimation(.easeInOut(duration: 0.15)) {
                    selectedDateKey = (selectedDateKey == dateKey) ? nil : dateKey
                }
            } label: {
                VStack(spacing: 3) {
                    Text("\(dayNumber)")
                        .font(.system(size: 11, weight: slot.isToday || isSelected ? .bold : .medium, design: .monospaced))
                        .foregroundStyle(hasTrades ? palette.primaryText : palette.mutedText)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Spacer(minLength: 0)

                    if let stats, hasTrades {
                        Text(CalendarHelper.formatCompactCellPnl(stats.pnl))
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(isWin ? palette.accent : (isLoss ? Color(hex: 0xFB7185) : palette.secondaryText))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)

                        Text(languageManager.tr(.calendarCellTradesShort, stats.tradesCount))
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(palette.mutedText)
                    }
                }
                .padding(6)
                .frame(height: 58)
                .background(cellBg, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(borderColor, lineWidth: isSelected ? 1.5 : 1)
                }
            }
            .buttonStyle(.plain)
        } else {
            Color.clear
                .frame(height: 58)
        }
    }

    @ViewBuilder
    private func selectedDaySection(
        statsByDate: [String: CalendarDayStats],
        accountMap: [Int: TradingAccount],
        palette: TradeBookTheme.Palette
    ) -> some View {
        if let dateKey = selectedDateKey {
            let dayStats = statsByDate[dateKey]
            let dayTrades = tradesStore.trades.filter { CalendarHelper.dateKey(fromTrade: $0) == dateKey }

            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(dateKey)
                            .font(TradeTypography.symbol)
                            .foregroundStyle(palette.primaryText)
                        if let dayStats {
                            Text(languageManager.tr(.calendarDayStats, dayStats.tradesCount, String(format: "%.0f%%", dayStats.winRate)))
                                .font(TradeTypography.caption)
                                .foregroundStyle(palette.mutedText)
                        }
                    }

                    Spacer()

                    if let dayStats {
                        Text(TradeFormatters.signedCurrency(dayStats.pnl))
                            .font(TradeTypography.numericLarge)
                            .foregroundStyle(dayStats.pnl >= 0 ? palette.accent : Color(hex: 0xFB7185))
                    }
                }

                if dayTrades.isEmpty {
                    Text(languageManager.tr(.calendarNoTradesForDay))
                        .font(TradeTypography.label)
                        .foregroundStyle(palette.mutedText)
                        .padding(.vertical, 8)
                } else {
                    VStack(spacing: 0) {
                        ForEach(Array(dayTrades.enumerated()), id: \.element.id) { index, trade in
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

                            if index < dayTrades.count - 1 {
                                Divider().overlay(palette.divider)
                            }
                        }
                    }
                }
            }
        } else {
            HStack(spacing: 8) {
                Image(systemName: "hand.tap")
                    .font(.system(size: 13))
                    .foregroundStyle(palette.accent)
                Text(languageManager.tr(.calendarTapDayHint))
                    .font(TradeTypography.label)
                    .foregroundStyle(palette.mutedText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 6)
        }
    }

    private func shiftMonth(by delta: Int) {
        var nextMonth = currentMonth + delta
        var nextYear = currentYear
        if nextMonth < 1 {
            nextMonth = 12
            nextYear -= 1
        } else if nextMonth > 12 {
            nextMonth = 1
            nextYear += 1
        }
        currentYear = nextYear
        currentMonth = nextMonth
        selectedDateKey = nil
        let key = CalendarHelper.monthKey(year: nextYear, month: nextMonth)
        Task {
            await analyticsStore.selectMonth(key, accountId: accountsStore.activeAccountId)
        }
    }

    private func jumpToToday() {
        let comps = Calendar.current.dateComponents([.year, .month], from: Date())
        currentYear = comps.year ?? currentYear
        currentMonth = comps.month ?? currentMonth
        selectedDateKey = CalendarHelper.todayKey()
        let key = CalendarHelper.monthKey(year: currentYear, month: currentMonth)
        Task {
            await analyticsStore.selectMonth(key, accountId: accountsStore.activeAccountId)
        }
    }

    private func buildDailyStatsMap() -> [String: CalendarDayStats] {
        var map: [String: CalendarDayStats] = [:]

        if let activity = analyticsStore.analytics?.dailyActivity {
            for item in activity {
                map[item.date] = CalendarDayStats(
                    dateKey: item.date,
                    pnl: item.totalPnl,
                    tradesCount: item.tradesCount,
                    winningTrades: item.winningTrades ?? 0,
                    losingTrades: item.losingTrades ?? 0,
                    winRate: item.winRate ?? 0,
                    grossProfit: item.grossProfit ?? 0,
                    grossLoss: item.grossLoss ?? 0
                )
            }
        }

        // Enhance with loaded closed trades in memory
        let grouped = Dictionary(grouping: tradesStore.trades.filter(\.isClosed)) { trade in
            CalendarHelper.dateKey(fromTrade: trade) ?? ""
        }
        for (dateKey, dayTrades) in grouped where !dateKey.isEmpty {
            let pnlSum = dayTrades.reduce(0) { $0 + $1.pnl }
            let wins = dayTrades.filter { $0.pnl > 0 }
            let losses = dayTrades.filter { $0.pnl < 0 }
            let gp = wins.reduce(0) { $0 + $1.pnl }
            let gl = abs(losses.reduce(0) { $0 + $1.pnl })
            let wr = dayTrades.isEmpty ? 0 : (Double(wins.count) / Double(dayTrades.count)) * 100.0

            map[dateKey] = CalendarDayStats(
                dateKey: dateKey,
                pnl: pnlSum,
                tradesCount: dayTrades.count,
                winningTrades: wins.count,
                losingTrades: losses.count,
                winRate: wr,
                grossProfit: gp,
                grossLoss: gl
            )
        }

        return map
    }

    private func reloadData() async {
        async let analyticsTask: () = analyticsStore.loadAnalytics(accountId: accountsStore.activeAccountId)
        async let tradesTask: () = tradesStore.loadTrades(accountId: accountsStore.activeAccountId)
        _ = await (analyticsTask, tradesTask)
    }
}
