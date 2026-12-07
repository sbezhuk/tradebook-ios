import SwiftUI

struct TradesJournalView: View {
    @Environment(\.colorScheme) private var colorScheme

    let accountsStore: AccountsStore
    @Bindable var tradesStore: TradesStore
    let onOpenAccounts: () -> Void

    @State private var selectedTrade: Trade?
    @State private var isCreatingTrade = false
    @State private var editingTrade: Trade?
    @State private var closingTrade: Trade?

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)

        ZStack {
            AuthBackgroundView()

            ScrollView {
                VStack(spacing: 14) {
                    // Header with Account Switcher & New Trade CTA
                    HStack {
                        AccountSwitcherPill(accountsStore: accountsStore, onTap: onOpenAccounts)
                        Spacer()
                        Button {
                            isCreatingTrade = true
                        } label: {
                            Label("Нова угода", systemImage: "plus")
                                .font(.caption.weight(.bold))
                                .foregroundStyle(palette.accentText)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 9)
                                .background(palette.accent, in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    // Search bar
                    HStack(spacing: 8) {
                        Image(systemName: "magnifyingglass")
                            .font(.subheadline)
                            .foregroundStyle(palette.mutedText)

                        TextField("Пошук за символом (напр. BTC)...", text: $tradesStore.filters.symbol)
                            .font(.subheadline)
                            .foregroundStyle(palette.primaryText)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .submitLabel(.search)
                            .onSubmit {
                                Task {
                                    await reload()
                                }
                            }

                        if !tradesStore.filters.symbol.isEmpty {
                            Button("Очистити", systemImage: "xmark.circle.fill") {
                                tradesStore.filters.symbol = ""
                                Task {
                                    await reload()
                                }
                            }
                            .labelStyle(.iconOnly)
                            .foregroundStyle(palette.mutedText)
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(palette.inputBackground, in: Capsule())
                    .overlay {
                        Capsule().strokeBorder(palette.inputBorder, lineWidth: 1)
                    }

                    // Filter Chips
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            statusFilterMenu(palette: palette)
                            directionFilterMenu(palette: palette)
                            marketFilterMenu(palette: palette)
                            sortFilterMenu(palette: palette)

                            if !tradesStore.filters.isEmpty {
                                Button("Скинути") {
                                    tradesStore.resetFilters()
                                    Task {
                                        await reload()
                                    }
                                }
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(palette.errorText)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .background(palette.errorBackground, in: Capsule())
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    if let error = tradesStore.errorMessage {
                        StatusBanner(kind: .error, message: error)
                    }

                    if tradesStore.isLoading && tradesStore.trades.isEmpty {
                        ProgressView()
                            .tint(palette.accent)
                            .padding(.vertical, 48)
                    } else if tradesStore.trades.isEmpty {
                        emptyStateCard(palette: palette)
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(tradesStore.trades) { trade in
                                let account = trade.accountId.flatMap { id in
                                    accountsStore.accounts.first { $0.id == id }
                                }
                                Button {
                                    selectedTrade = trade
                                } label: {
                                    TradeRowCard(trade: trade, account: account)
                                }
                                .buttonStyle(.plain)
                                .onAppear {
                                    if trade.id == tradesStore.trades.last?.id, tradesStore.hasMore {
                                        Task {
                                            await tradesStore.loadMore(accountId: accountsStore.activeAccountId)
                                        }
                                    }
                                }
                            }

                            if tradesStore.isLoadingMore {
                                ProgressView()
                                    .tint(palette.accent)
                                    .padding(.vertical, 12)
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .refreshable {
                await reload()
            }
        }
        .task(id: accountsStore.activeAccountId) {
            await reload()
        }
        .sheet(item: $selectedTrade) { trade in
            let account = trade.accountId.flatMap { id in
                accountsStore.accounts.first { $0.id == id }
            }
            TradeDetailView(
                trade: trade,
                account: account,
                onEdit: { editingTrade = trade },
                onCloseTrade: { closingTrade = trade },
                onDelete: {
                    try? await tradesStore.deleteTrade(id: trade.id)
                    await accountsStore.loadAccounts()
                }
            )
        }
        .sheet(isPresented: $isCreatingTrade) {
            TradeFormSheet(
                accountsStore: accountsStore,
                tradesStore: tradesStore,
                onSaved: {
                    await reloadAndSyncAccounts()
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
                    await reloadAndSyncAccounts()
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
                    await reloadAndSyncAccounts()
                }
            )
        }
    }

    private func emptyStateCard(palette: TradeBookTheme.Palette) -> some View {
        GlassPanel(cornerRadius: 24) {
            VStack(spacing: 14) {
                Image(systemName: "tray")
                    .font(.largeTitle)
                    .foregroundStyle(palette.accent)
                    .frame(width: 60, height: 60)
                    .background(palette.accentSoftBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                Text("Угод не знайдено")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(palette.primaryText)

                Text(
                    tradesStore.filters.isEmpty
                        ? "Додайте першу угоду вручну, щоб почати вести торговий щоденник."
                        : "Спробуйте змінити параметри пошуку або скинути фільтри."
                )
                .font(.caption)
                .foregroundStyle(palette.secondaryText)
                .multilineTextAlignment(.center)

                Button {
                    isCreatingTrade = true
                } label: {
                    Label("Додати угоду", systemImage: "plus")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(palette.accentText)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 11)
                        .background(palette.accent, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: .infinity)
            .padding(28)
        }
    }

    private func statusFilterMenu(palette: TradeBookTheme.Palette) -> some View {
        Menu {
            Button("Усі статуси") {
                tradesStore.filters.status = nil
                Task { await reload() }
            }
            ForEach(TradeStatus.allCases) { status in
                Button(status.title) {
                    tradesStore.filters.status = status
                    Task { await reload() }
                }
            }
        } label: {
            filterChip(
                label: tradesStore.filters.status?.title ?? "Статус",
                isActive: tradesStore.filters.status != nil,
                palette: palette
            )
        }
    }

    private func directionFilterMenu(palette: TradeBookTheme.Palette) -> some View {
        Menu {
            Button("Усі напрямки") {
                tradesStore.filters.direction = nil
                Task { await reload() }
            }
            ForEach(DirectionType.allCases) { dir in
                Button(dir.title) {
                    tradesStore.filters.direction = dir
                    Task { await reload() }
                }
            }
        } label: {
            filterChip(
                label: tradesStore.filters.direction?.title ?? "Напрямок",
                isActive: tradesStore.filters.direction != nil,
                palette: palette
            )
        }
    }

    private func marketFilterMenu(palette: TradeBookTheme.Palette) -> some View {
        Menu {
            Button("Усі ринки") {
                tradesStore.filters.market = nil
                Task { await reload() }
            }
            ForEach(MarketType.allCases) { market in
                Button(market.title) {
                    tradesStore.filters.market = market
                    Task { await reload() }
                }
            }
        } label: {
            filterChip(
                label: tradesStore.filters.market?.title ?? "Ринок",
                isActive: tradesStore.filters.market != nil,
                palette: palette
            )
        }
    }

    private func sortFilterMenu(palette: TradeBookTheme.Palette) -> some View {
        Menu {
            ForEach(TradeSortOption.allCases) { option in
                Button(option.title) {
                    tradesStore.filters.sortBy = option
                    Task { await reload() }
                }
            }
        } label: {
            filterChip(
                label: tradesStore.filters.sortBy.title,
                isActive: tradesStore.filters.sortBy != .dateDesc,
                palette: palette
            )
        }
    }

    private func filterChip(label: String, isActive: Bool, palette: TradeBookTheme.Palette) -> some View {
        HStack(spacing: 4) {
            Text(label)
            Image(systemName: "chevron.down")
                .font(.caption2)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(isActive ? palette.accentText : palette.secondaryText)
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(isActive ? palette.accent : palette.glassSurface, in: Capsule())
        .overlay {
            Capsule().strokeBorder(isActive ? .clear : palette.glassBorder, lineWidth: 1)
        }
    }

    private func reload() async {
        await tradesStore.loadTrades(accountId: accountsStore.activeAccountId)
    }

    private func reloadAndSyncAccounts() async {
        await tradesStore.loadTrades(accountId: accountsStore.activeAccountId)
        await accountsStore.loadAccounts()
    }
}
