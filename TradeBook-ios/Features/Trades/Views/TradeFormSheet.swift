import SwiftUI

struct TradeFormSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(LanguageManager.self) private var languageManager

    let accountsStore: AccountsStore
    let tradesStore: TradesStore
    let editingTrade: Trade?
    let closeMode: Bool
    let onSaved: () async -> Void

    @State private var selectedAccountId: Int?
    @State private var symbol = ""
    @State private var market: MarketType = .crypto
    @State private var direction: DirectionType = .long
    @State private var status: TradeStatus = .open
    @State private var entryPriceText = ""
    @State private var exitPriceText = ""
    @State private var quantityText = ""
    @State private var stopLossText = ""
    @State private var takeProfitText = ""
    @State private var feesText = "0"
    @State private var fundingText = "0"
    @State private var manualPnlText = ""
    @State private var entryDate = Date()
    @State private var exitDate = Date()
    @State private var tagsText = ""
    @State private var setupNotes = ""
    @State private var postTradeNotes = ""
    @State private var disciplineRating = 5
    @State private var followedRules = true
    @State private var chartUrl = ""

    @State private var isSaving = false
    @State private var errorMessage: String?

    private static let quickTags = [
        "Breakout",
        "SupportBounce",
        "TrendContinuation",
        "FVG",
        "LondonOpen",
        "NYSession",
    ]

    init(
        accountsStore: AccountsStore,
        tradesStore: TradesStore,
        editingTrade: Trade? = nil,
        closeMode: Bool = false,
        onSaved: @escaping () async -> Void
    ) {
        self.accountsStore = accountsStore
        self.tradesStore = tradesStore
        self.editingTrade = editingTrade
        self.closeMode = closeMode
        self.onSaved = onSaved

        if let trade = editingTrade {
            _selectedAccountId = State(initialValue: trade.accountId)
            _symbol = State(initialValue: trade.symbol)
            _market = State(initialValue: MarketType(rawValue: trade.market.uppercased()) ?? .crypto)
            _direction = State(initialValue: DirectionType(rawValue: trade.direction.uppercased()) ?? .long)
            _status = State(initialValue: closeMode ? .closed : (TradeStatus(rawValue: trade.status.uppercased()) ?? .open))
            _entryPriceText = State(initialValue: Self.formatNumber(trade.entryPrice))
            _exitPriceText = State(initialValue: trade.exitPrice.map(Self.formatNumber) ?? "")
            _quantityText = State(initialValue: Self.formatNumber(trade.quantity))
            _stopLossText = State(initialValue: trade.stopLoss.map(Self.formatNumber) ?? "")
            _takeProfitText = State(initialValue: trade.takeProfit.map(Self.formatNumber) ?? "")
            _feesText = State(initialValue: Self.formatNumber(trade.fees))
            _fundingText = State(initialValue: Self.formatNumber(trade.funding ?? 0))
            _manualPnlText = State(initialValue: "")
            _entryDate = State(initialValue: TradeDateFormatter.parse(trade.entryDate) ?? Date())
            _exitDate = State(initialValue: TradeDateFormatter.parse(trade.exitDate) ?? Date())
            _tagsText = State(initialValue: trade.tags ?? "")
            _setupNotes = State(initialValue: trade.setupNotes ?? "")
            _postTradeNotes = State(initialValue: trade.postTradeNotes ?? "")
            _disciplineRating = State(initialValue: trade.disciplineRating)
            _followedRules = State(initialValue: trade.followedRules)
            _chartUrl = State(initialValue: trade.chartUrl ?? "")
        } else {
            let defaultId = accountsStore.activeAccountId
                ?? accountsStore.accounts.first(where: \.isDefault)?.id
                ?? accountsStore.accounts.first?.id
            _selectedAccountId = State(initialValue: defaultId)
        }
    }

    private var navigationTitleText: String {
        if closeMode { return languageManager.tr(.tradeFormCloseTitle) }
        return languageManager.tr(editingTrade == nil ? .tradeFormNewTitle : .tradeFormEditTitle)
    }

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)

        NavigationStack {
            ZStack {
                AuthBackgroundView()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        if let errorMessage {
                            StatusBanner(kind: .error, message: errorMessage)
                        }

                        // 1. Basic Info
                        VStack(alignment: .leading, spacing: 14) {
                            sectionTitle(languageManager.tr(.tradeFormSectionGeneral), palette: palette)

                            if !accountsStore.accounts.isEmpty {
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(languageManager.tr(.tradeFormAccount))
                                        .font(TradeTypography.label)
                                        .foregroundStyle(palette.secondaryText)

                                    let selectedAccount = accountsStore.accounts.first { $0.id == selectedAccountId }

                                    Menu {
                                        ForEach(accountsStore.accounts) { account in
                                            Button {
                                                selectedAccountId = account.id
                                            } label: {
                                                HStack {
                                                    Text("\(account.name) (\(account.platformDisplay))")
                                                    if selectedAccountId == account.id {
                                                        Image(systemName: "checkmark")
                                                    }
                                                }
                                            }
                                        }
                                    } label: {
                                        HStack(spacing: 9) {
                                            Circle()
                                                .fill(selectedAccount.map { Color(hexString: $0.color) } ?? palette.accent)
                                                .frame(width: 9, height: 9)
                                                .frame(width: 16)

                                            Text(selectedAccount?.name ?? languageManager.tr(.tradeFormSelectAccount))
                                                .font(TradeTypography.bodyMedium)
                                                .foregroundStyle(palette.primaryText)

                                            if let selectedAccount {
                                                Text("• \(selectedAccount.platformDisplay)")
                                                    .font(TradeTypography.caption)
                                                    .foregroundStyle(palette.mutedText)
                                            }

                                            Spacer()

                                            Image(systemName: "chevron.up.chevron.down")
                                                .font(.system(size: 11, weight: .semibold))
                                                .foregroundStyle(palette.mutedText)
                                        }
                                        .padding(.horizontal, 12)
                                        .frame(height: 42)
                                        .background {
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .fill(palette.inputBackground)
                                        }
                                        .overlay {
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .strokeBorder(palette.inputBorder, lineWidth: 1)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }

                            GlassTextField(
                                label: languageManager.tr(.tradeFormSymbol),
                                placeholder: "BTC/USDT",
                                systemImage: "bitcoinsign.circle",
                                text: $symbol
                            )

                            VStack(alignment: .leading, spacing: 6) {
                                Text(languageManager.tr(.tradeFormDirection))
                                    .font(TradeTypography.label)
                                    .foregroundStyle(palette.secondaryText)

                                GlassSegmentedPicker(
                                    options: DirectionType.allCases,
                                    selection: $direction
                                ) { languageManager.tr($0.titleKey) }
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text(languageManager.tr(.tradeFormStatus))
                                    .font(TradeTypography.label)
                                    .foregroundStyle(palette.secondaryText)

                                GlassSegmentedPicker(
                                    options: TradeStatus.allCases,
                                    selection: $status
                                ) { languageManager.tr($0.titleKey) }

                                if status == .planned {
                                    HStack(alignment: .top, spacing: 8) {
                                        Image(systemName: "info.circle.fill")
                                            .font(.caption)
                                            .foregroundStyle(palette.accent)
                                            .padding(.top, 1)
                                        Text(languageManager.tr(.tradeFormStatusPlannedHint))
                                            .font(TradeTypography.caption)
                                            .foregroundStyle(palette.secondaryText)
                                            .fixedSize(horizontal: false, vertical: true)
                                    }
                                    .padding(10)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(palette.accentSoftBackground, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                                }
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text(languageManager.tr(.tradeFormMarket))
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(palette.secondaryText)

                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        ForEach(MarketType.allCases) { m in
                                            let selected = market == m
                                            Button {
                                                market = m
                                            } label: {
                                                Text(languageManager.tr(m.titleKey))
                                                    .font(.caption.weight(.semibold))
                                                    .foregroundStyle(selected ? palette.accentText : palette.secondaryText)
                                                    .padding(.horizontal, 12)
                                                    .padding(.vertical, 7)
                                                    .background(
                                                        selected ? palette.accent : palette.inputBackground,
                                                        in: Capsule()
                                                    )
                                                    .overlay {
                                                        Capsule().strokeBorder(selected ? .clear : palette.inputBorder, lineWidth: 1)
                                                    }
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                            }
                        }

                        Divider().overlay(palette.divider)

                        // 2. Prices, Quantities & Dates
                        VStack(alignment: .leading, spacing: 14) {
                            sectionTitle(languageManager.tr(.tradeFormSectionExecution), palette: palette)

                            HStack(spacing: 12) {
                                GlassTextField(
                                    label: languageManager.tr(.tradeFormEntryPrice),
                                    placeholder: "0.00",
                                    systemImage: "arrow.down.right",
                                    text: $entryPriceText,
                                    keyboardType: .decimalPad
                                )

                                GlassTextField(
                                    label: languageManager.tr(.tradeFormQuantity),
                                    placeholder: "1.0",
                                    systemImage: "number",
                                    text: $quantityText,
                                    keyboardType: .decimalPad
                                )
                            }

                            if status == .closed || (status != .planned && !exitPriceText.isEmpty) {
                                GlassTextField(
                                    label: languageManager.tr(.tradeFormExitPrice),
                                    placeholder: "0.00",
                                    systemImage: "arrow.up.right",
                                    text: $exitPriceText,
                                    keyboardType: .decimalPad
                                )
                            }

                            HStack(spacing: 12) {
                                GlassTextField(
                                    label: languageManager.tr(.tradeFormStopLoss),
                                    placeholder: languageManager.tr(.commonOptional),
                                    systemImage: "shield.slash",
                                    text: $stopLossText,
                                    keyboardType: .decimalPad
                                )

                                GlassTextField(
                                    label: languageManager.tr(.tradeFormTakeProfit),
                                    placeholder: languageManager.tr(.commonOptional),
                                    systemImage: "target",
                                    text: $takeProfitText,
                                    keyboardType: .decimalPad
                                )
                            }

                            HStack(spacing: 12) {
                                GlassTextField(
                                    label: languageManager.tr(.tradeFormFees),
                                    placeholder: "0.00",
                                    systemImage: "percent",
                                    text: $feesText,
                                    keyboardType: .decimalPad
                                )

                                GlassTextField(
                                    label: languageManager.tr(.tradeFormFunding),
                                    placeholder: "0.00",
                                    systemImage: "dollarsign.arrow.circlepath",
                                    text: $fundingText,
                                    keyboardType: .numbersAndPunctuation
                                )
                            }

                            if status == .closed {
                                GlassTextField(
                                    label: languageManager.tr(.tradeFormManualPnl),
                                    placeholder: languageManager.tr(.tradeFormManualPnlPlaceholder),
                                    systemImage: "dollarsign.circle",
                                    text: $manualPnlText,
                                    keyboardType: .numbersAndPunctuation
                                )
                            }

                            GlassDateField(
                                label: languageManager.tr(.tradeFormEntryDate),
                                systemImage: "calendar",
                                date: $entryDate
                            )

                            if status == .closed {
                                GlassDateField(
                                    label: languageManager.tr(.tradeFormExitDate),
                                    systemImage: "clock",
                                    date: $exitDate
                                )
                            }
                        }

                        Divider().overlay(palette.divider)

                        // 3. Psychology & Notes
                        VStack(alignment: .leading, spacing: 14) {
                            sectionTitle(languageManager.tr(.tradeFormSectionPsychology), palette: palette)

                            GlassTextField(
                                label: languageManager.tr(.tradeFormTags),
                                placeholder: "Breakout, FVG, NYSession",
                                systemImage: "tag",
                                text: $tagsText
                            )

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(Self.quickTags, id: \.self) { tag in
                                        let isSelected = hasTag(tag)
                                        Button {
                                            toggleTag(tag)
                                        } label: {
                                            HStack(spacing: 4) {
                                                if isSelected {
                                                    Image(systemName: "checkmark")
                                                        .font(.system(size: 10, weight: .bold))
                                                }
                                                Text("#\(tag)")
                                            }
                                            .font(TradeTypography.label.weight(isSelected ? .semibold : .medium))
                                            .foregroundStyle(isSelected ? palette.accentText : palette.secondaryText)
                                            .padding(.horizontal, 11)
                                            .padding(.vertical, 6)
                                            .background(
                                                isSelected ? palette.accent : palette.inputBackground,
                                                in: Capsule()
                                            )
                                            .overlay {
                                                Capsule()
                                                    .strokeBorder(isSelected ? .clear : palette.inputBorder, lineWidth: 1)
                                            }
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text(languageManager.tr(.tradeFormDisciplineRating, disciplineRating))
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(palette.secondaryText)

                                HStack(spacing: 10) {
                                    ForEach(1...5, id: \.self) { star in
                                        Button {
                                            disciplineRating = star
                                        } label: {
                                            Image(systemName: star <= disciplineRating ? "star.fill" : "star")
                                                .font(.title3)
                                                .foregroundStyle(star <= disciplineRating ? palette.warningText : palette.mutedText)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }

                            Toggle(languageManager.tr(.tradeFormFollowedRules), isOn: $followedRules)
                                .font(TradeTypography.bodyMedium)
                                .foregroundStyle(palette.primaryText)
                                .tint(palette.accent.opacity(0.85))

                            GlassTextEditor(
                                label: languageManager.tr(.tradeFormSetupNotes),
                                placeholder: languageManager.tr(.tradeFormSetupNotesPlaceholder),
                                text: $setupNotes
                            )

                            GlassTextEditor(
                                label: languageManager.tr(.tradeFormPostTradeNotes),
                                placeholder: languageManager.tr(.tradeFormPostTradeNotesPlaceholder),
                                text: $postTradeNotes
                            )

                            GlassTextField(
                                label: languageManager.tr(.tradeFormChartUrl),
                                placeholder: "https://www.tradingview.com/...",
                                systemImage: "link",
                                text: $chartUrl,
                                keyboardType: .URL
                            )
                        }

                        Button {
                            Task {
                                await save()
                            }
                        } label: {
                            HStack(spacing: 8) {
                                if isSaving {
                                    ProgressView()
                                        .tint(palette.accentText)
                                        .controlSize(.small)
                                }
                                Text(
                                    languageManager.tr(
                                        closeMode
                                            ? .tradeFormSubmitClose
                                            : (editingTrade == nil ? .tradeFormSubmitCreate : .tradeFormSubmitUpdate)
                                    )
                                )
                                    .font(.subheadline.weight(.bold))
                            }
                            .foregroundStyle(palette.accentText)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(palette.accent, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .disabled(isSaving)
                        .padding(.top, 4)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 20)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle(navigationTitleText)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(languageManager.tr(.commonCancel)) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(languageManager.tr(closeMode ? .commonClose : .commonSave)) {
                        Task {
                            await save()
                        }
                    }
                    .tint(palette.accent)
                    .disabled(isSaving)
                }
            }
        }
    }

    private func sectionTitle(_ title: String, palette: TradeBookTheme.Palette) -> some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .textCase(.uppercase)
            .tracking(0.6)
            .foregroundStyle(palette.mutedText)
    }

    private func parsedTags() -> [String] {
        tagsText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    private func hasTag(_ tag: String) -> Bool {
        parsedTags().contains { $0.caseInsensitiveCompare(tag) == .orderedSame }
    }

    private func toggleTag(_ tag: String) {
        var current = parsedTags()
        if let idx = current.firstIndex(where: { $0.caseInsensitiveCompare(tag) == .orderedSame }) {
            current.remove(at: idx)
        } else {
            current.append(tag)
        }
        tagsText = current.joined(separator: ", ")
    }

    private func save() async {
        let cleanSymbol = symbol.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanSymbol.isEmpty else {
            errorMessage = languageManager.tr(.tradeFormErrorSymbol)
            return
        }
        guard let entryPrice = parseDecimal(entryPriceText), entryPrice > 0 else {
            errorMessage = languageManager.tr(.tradeFormErrorEntryPrice)
            return
        }
        guard let quantity = parseDecimal(quantityText), quantity > 0 else {
            errorMessage = languageManager.tr(.tradeFormErrorQuantity)
            return
        }

        let exitPrice = status == .planned ? nil : parseDecimal(exitPriceText)
        if status == .closed && exitPrice == nil && parseDecimal(manualPnlText) == nil {
            errorMessage = languageManager.tr(.tradeFormErrorExitOrPnl)
            return
        }

        errorMessage = nil
        isSaving = true
        defer { isSaving = false }

        let entryIso = TradeDateFormatter.toISOString(entryDate)
        let exitIso = status == .closed ? TradeDateFormatter.toISOString(exitDate) : nil
        let stopLoss = parseDecimal(stopLossText)
        let takeProfit = parseDecimal(takeProfitText)
        let fees = max(0, parseDecimal(feesText) ?? 0)
        let funding = parseDecimal(fundingText) ?? 0
        let manualPnl = status == .closed ? parseDecimal(manualPnlText) : nil
        let cleanSetup = setupNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPost = postTradeNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanChart = chartUrl.trimmingCharacters(in: .whitespacesAndNewlines)

        do {
            if let editingTrade {
                let request = TradeUpdateRequest(
                    accountId: selectedAccountId,
                    symbol: cleanSymbol,
                    market: market.rawValue,
                    direction: direction.rawValue,
                    status: status.rawValue,
                    entryDate: entryIso,
                    exitDate: exitIso,
                    entryPrice: entryPrice,
                    exitPrice: exitPrice,
                    quantity: quantity,
                    stopLoss: stopLoss,
                    takeProfit: takeProfit,
                    fees: fees,
                    funding: funding,
                    pnl: manualPnl,
                    tags: tagsText.trimmingCharacters(in: .whitespacesAndNewlines),
                    setupNotes: cleanSetup.isEmpty ? nil : cleanSetup,
                    postTradeNotes: cleanPost.isEmpty ? nil : cleanPost,
                    disciplineRating: disciplineRating,
                    followedRules: followedRules,
                    chartUrl: cleanChart.isEmpty ? nil : cleanChart
                )
                _ = try await tradesStore.updateTrade(id: editingTrade.id, request: request)
            } else {
                let request = TradeCreateRequest(
                    accountId: selectedAccountId,
                    symbol: cleanSymbol,
                    market: market.rawValue,
                    direction: direction.rawValue,
                    status: status.rawValue,
                    entryDate: entryIso,
                    exitDate: exitIso,
                    entryPrice: entryPrice,
                    exitPrice: exitPrice,
                    quantity: quantity,
                    stopLoss: stopLoss,
                    takeProfit: takeProfit,
                    fees: fees,
                    funding: funding,
                    pnl: manualPnl,
                    tags: tagsText.trimmingCharacters(in: .whitespacesAndNewlines),
                    setupNotes: cleanSetup.isEmpty ? nil : cleanSetup,
                    postTradeNotes: cleanPost.isEmpty ? nil : cleanPost,
                    disciplineRating: disciplineRating,
                    followedRules: followedRules,
                    chartUrl: cleanChart.isEmpty ? nil : cleanChart
                )
                _ = try await tradesStore.createTrade(request)
            }

            await onSaved()
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func parseDecimal(_ text: String) -> Double? {
        let normalized = text
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        guard !normalized.isEmpty else { return nil }
        return Double(normalized)
    }

    private static func formatNumber(_ value: Double) -> String {
        if value == value.rounded() {
            return String(format: "%.0f", value)
        }
        return String(value)
    }
}
