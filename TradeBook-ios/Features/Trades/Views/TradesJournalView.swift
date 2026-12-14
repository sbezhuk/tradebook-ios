import SwiftUI

struct TradesJournalView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(LanguageManager.self) private var languageManager

    let accountsStore: AccountsStore
    @Bindable var tradesStore: TradesStore
    let onOpenAccounts: () -> Void

    @State private var selectedTrade: Trade?
    @State private var isCreatingTrade = false
    @State private var editingTrade: Trade?
    @State private var closingTrade: Trade?
    @FocusState private var isSearchFocused: Bool

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)
        let accountMap = Dictionary(uniqueKeysWithValues: accountsStore.accounts.map { ($0.id, $0) })

        NavigationStack {
            ZStack {
                AuthBackgroundView()

                List {
                    // Custom Glass Search & Filter Chips
                    Section {
                        VStack(spacing: 10) {
                            HStack(spacing: 9) {
                                Image(systemName: "magnifyingglass")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(isSearchFocused ? palette.accent : palette.mutedText)
                                    .frame(width: 16)

                                TextField(
                                    "",
                                    text: $tradesStore.filters.symbol,
                                    prompt: Text(languageManager.tr(.tradesSearchPlaceholder))
                                        .font(TradeTypography.body)
                                        .foregroundStyle(palette.mutedText)
                                )
                                .font(TradeTypography.body)
                                .foregroundStyle(palette.primaryText)
                                .textInputAutocapitalization(.characters)
                                .autocorrectionDisabled()
                                .submitLabel(.search)
                                .focused($isSearchFocused)
                                .frame(maxWidth: .infinity, minHeight: 22, alignment: .leading)
                                .onSubmit {
                                    Task { await reload() }
                                }

                                if !tradesStore.filters.symbol.isEmpty {
                                    Button(languageManager.tr(.commonClear), systemImage: "xmark.circle.fill") {
                                        tradesStore.filters.symbol = ""
                                        Task { await reload() }
                                    }
                                    .labelStyle(.iconOnly)
                                    .font(.system(size: 14))
                                    .foregroundStyle(palette.mutedText)
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 12)
                            .frame(height: 42)
                            .background {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(palette.inputBackground)
                            }
                            .overlay {
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(
                                        isSearchFocused ? palette.inputFocusedBorder : palette.inputBorder,
                                        lineWidth: isSearchFocused ? 1.25 : 1
                                    )
                            }

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    marketFilterMenu(palette: palette)
                                    directionFilterMenu(palette: palette)
                                    statusFilterMenu(palette: palette)
                                    sortFilterMenu(palette: palette)

                                    if !tradesStore.filters.isEmpty {
                                        Button(languageManager.tr(.commonReset)) {
                                            tradesStore.resetFilters()
                                            Task { await reload() }
                                        }
                                        .font(TradeTypography.label.weight(.semibold))
                                        .foregroundStyle(palette.errorText)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(palette.errorBackground, in: Capsule())
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                        .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 10, trailing: 16))
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                    }

                    if let error = tradesStore.errorMessage {
                        Section {
                            StatusBanner(kind: .error, message: error)
                                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 8, trailing: 16))
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                        }
                    }

                    if tradesStore.isLoading && tradesStore.trades.isEmpty {
                        Section {
                            ProgressView(languageManager.tr(.tradesLoading))
                                .tint(palette.accent)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 48)
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                        }
                    } else if tradesStore.trades.isEmpty {
                        Section {
                            emptyStateCard(palette: palette)
                                .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                        }
                    } else {
                        Section {
                            ForEach(tradesStore.trades) { trade in
                                let account = trade.accountId.flatMap { accountMap[$0] }
                                TradeRowCard(
                                    trade: trade,
                                    account: account,
                                    showAccountBadge: accountsStore.accounts.count > 1
                                )
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    selectedTrade = trade
                                }
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    Button(role: .destructive) {
                                        Task {
                                            try? await tradesStore.deleteTrade(id: trade.id)
                                            await accountsStore.loadAccounts()
                                        }
                                    } label: {
                                        Label(languageManager.tr(.commonDelete), systemImage: "trash")
                                    }

                                    Button {
                                        editingTrade = trade
                                    } label: {
                                        Label(languageManager.tr(.commonEdit), systemImage: "pencil")
                                    }
                                    .tint(palette.accent)
                                }
                                .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                    if trade.isOpen {
                                        Button {
                                            closingTrade = trade
                                        } label: {
                                            Label(languageManager.tr(.commonClose), systemImage: "checkmark.circle")
                                        }
                                        .tint(Color(hex: 0x10B981))
                                    }
                                }
                                .onAppear {
                                    if trade.id == tradesStore.trades.last?.id, tradesStore.hasMore {
                                        Task {
                                            await tradesStore.loadMore(accountId: accountsStore.activeAccountId)
                                        }
                                    }
                                }
                                .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.visible)
                                .listRowSeparatorTint(palette.divider)
                            }

                            if tradesStore.isLoadingMore {
                                ProgressView()
                                    .tint(palette.accent)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .listRowBackground(Color.clear)
                                    .listRowSeparator(.hidden)
                            }
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
                .scrollDismissesKeyboard(.interactively)
                .refreshable {
                    await Task {
                        await reload()
                    }.value
                }
            }
            .navigationTitle(languageManager.tr(.tradesJournalTitle))
            .navigationBarTitleDisplayMode(.inline)
            .onChange(of: tradesStore.filters.symbol) { _, newValue in
                if newValue.isEmpty {
                    Task { await reload() }
                }
            }
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    AccountSwitcherPill(accountsStore: accountsStore, onTap: onOpenAccounts)
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(languageManager.tr(.overviewToolbarNewTrade), systemImage: "plus") {
                        isCreatingTrade = true
                    }
                    .tint(palette.accent)
                }
            }
        }
        .task(id: accountsStore.activeAccountId) {
            await reload()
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
        GlassPanel(cornerRadius: 22) {
            VStack(spacing: 12) {
                Image(systemName: "line.3.horizontal.decrease.circle")
                    .font(.title2)
                    .foregroundStyle(palette.accent)
                    .frame(width: 48, height: 48)
                    .background(palette.accentSoftBackground, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                Text(languageManager.tr(.tradesEmptyTitle))
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(palette.primaryText)

                Text(
                    languageManager.tr(
                        tradesStore.filters.isEmpty
                            ? .tradesEmptySubtitleNoFilters
                            : .tradesEmptySubtitleFiltered
                    )
                )
                .font(.subheadline)
                .foregroundStyle(palette.secondaryText)
                .multilineTextAlignment(.center)

                Button {
                    isCreatingTrade = true
                } label: {
                    Label(languageManager.tr(.tradesAddButton), systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.accentText)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(palette.accent, in: Capsule())
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            }
            .frame(maxWidth: .infinity)
            .padding(28)
        }
    }

    private func statusFilterMenu(palette: TradeBookTheme.Palette) -> some View {
        Menu {
            Button(languageManager.tr(.tradesFilterAllStatuses)) {
                tradesStore.filters.status = nil
                Task { await reload() }
            }
            ForEach(TradeStatus.allCases) { status in
                Button(languageManager.tr(status.titleKey)) {
                    tradesStore.filters.status = status
                    Task { await reload() }
                }
            }
        } label: {
            filterChip(
                label: tradesStore.filters.status.map { languageManager.tr($0.titleKey) } ?? languageManager.tr(.tradesFilterAllStatuses),
                isActive: tradesStore.filters.status != nil,
                palette: palette
            )
        }
    }

    private func directionFilterMenu(palette: TradeBookTheme.Palette) -> some View {
        Menu {
            Button(languageManager.tr(.tradesFilterAllDirections)) {
                tradesStore.filters.direction = nil
                Task { await reload() }
            }
            ForEach(DirectionType.allCases) { dir in
                Button(languageManager.tr(dir.titleKey)) {
                    tradesStore.filters.direction = dir
                    Task { await reload() }
                }
            }
        } label: {
            filterChip(
                label: tradesStore.filters.direction.map { languageManager.tr($0.titleKey) } ?? languageManager.tr(.tradesFilterAllDirections),
                isActive: tradesStore.filters.direction != nil,
                palette: palette
            )
        }
    }

    private func marketFilterMenu(palette: TradeBookTheme.Palette) -> some View {
        Menu {
            Button(languageManager.tr(.tradesFilterAllMarkets)) {
                tradesStore.filters.market = nil
                Task { await reload() }
            }
            ForEach(MarketType.allCases) { market in
                Button(languageManager.tr(market.titleKey)) {
                    tradesStore.filters.market = market
                    Task { await reload() }
                }
            }
        } label: {
            filterChip(
                label: tradesStore.filters.market.map { languageManager.tr($0.titleKey) } ?? languageManager.tr(.tradesFilterAllMarkets),
                isActive: tradesStore.filters.market != nil,
                palette: palette
            )
        }
    }

    private func sortFilterMenu(palette: TradeBookTheme.Palette) -> some View {
        Menu {
            ForEach(TradeSortOption.allCases) { option in
                Button(languageManager.tr(option.titleKey)) {
                    tradesStore.filters.sortBy = option
                    Task { await reload() }
                }
            }
        } label: {
            filterChip(
                label: languageManager.tr(tradesStore.filters.sortBy.titleKey),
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
