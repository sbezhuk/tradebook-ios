import SwiftUI

struct DepositsSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(LanguageManager.self) private var languageManager

    let accountsStore: AccountsStore
    @Bindable var depositsStore: DepositsStore
    let onChanged: () async -> Void

    @State private var operationType: DepositOperationType = .deposit
    @State private var selectedAccountId: Int?
    @State private var amountText = ""
    @State private var operationDate = Date()
    @State private var note = ""
    @State private var historyFilter: DepositHistoryFilter = .all

    @State private var isSaving = false
    @State private var errorMessage: String?

    private static let presetAmounts = [100, 500, 1000, 5000]

    init(
        accountsStore: AccountsStore,
        depositsStore: DepositsStore,
        onChanged: @escaping () async -> Void
    ) {
        self.accountsStore = accountsStore
        self.depositsStore = depositsStore
        self.onChanged = onChanged

        let defaultId = accountsStore.activeAccountId
            ?? accountsStore.accounts.first(where: \.isDefault)?.id
            ?? accountsStore.accounts.first?.id
        _selectedAccountId = State(initialValue: defaultId)
    }

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)
        let accountMap = Dictionary(uniqueKeysWithValues: accountsStore.accounts.map { ($0.id, $0) })
        let items = depositsStore.filteredDeposits(by: historyFilter)

        NavigationStack {
            ZStack {
                AuthBackgroundView()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // 1. Capital Summary Strip
                        summaryStrip(palette: palette)

                        Divider().overlay(palette.divider)

                        // 2. New Deposit / Withdrawal Form
                        VStack(alignment: .leading, spacing: 14) {
                            sectionTitle(languageManager.tr(.depositsFormSection), palette: palette)

                            if let errorMessage {
                                StatusBanner(kind: .error, message: errorMessage)
                            }

                            GlassSegmentedPicker(
                                options: DepositOperationType.allCases,
                                selection: $operationType
                            ) { languageManager.tr($0.titleKey) }

                            if !accountsStore.accounts.isEmpty {
                                accountPicker(palette: palette)
                            }

                            GlassTextField(
                                label: languageManager.tr(.depositsFormAmount),
                                placeholder: "0.00",
                                systemImage: "dollarsign.circle",
                                text: $amountText,
                                keyboardType: .decimalPad
                            )

                            // Quick Amount Presets
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(Self.presetAmounts, id: \.self) { preset in
                                        Button {
                                            amountText = "\(preset)"
                                        } label: {
                                            Text("$\(preset)")
                                                .font(TradeTypography.numericCaption.weight(.semibold))
                                                .foregroundStyle(palette.secondaryText)
                                                .padding(.horizontal, 12)
                                                .padding(.vertical, 6)
                                                .background(palette.inputBackground, in: Capsule())
                                                .overlay {
                                                    Capsule().strokeBorder(palette.inputBorder, lineWidth: 1)
                                                }
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }

                            GlassDateField(
                                label: languageManager.tr(.depositsFormDate),
                                systemImage: "calendar",
                                date: $operationDate
                            )

                            GlassTextField(
                                label: languageManager.tr(.depositsFormNote),
                                placeholder: languageManager.tr(operationType == .deposit ? .depositsFormNotePlaceholderDeposit : .depositsFormNotePlaceholderWithdraw),
                                systemImage: "note.text",
                                text: $note
                            )

                            Button {
                                Task { await submit() }
                            } label: {
                                HStack(spacing: 8) {
                                    if isSaving {
                                        ProgressView()
                                            .tint(palette.accentText)
                                            .controlSize(.small)
                                    }
                                    Text(languageManager.tr(operationType == .deposit ? .depositsFormSubmitDeposit : .depositsFormSubmitWithdraw))
                                        .font(TradeTypography.bodyMedium.weight(.bold))
                                }
                                .foregroundStyle(palette.accentText)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(
                                    operationType == .deposit ? palette.accent : Color(hex: 0xF43F5E),
                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                                )
                            }
                            .buttonStyle(.plain)
                            .disabled(isSaving)
                        }

                        Divider().overlay(palette.divider)

                        // 3. Transaction History
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                sectionTitle(languageManager.tr(.depositsHistorySection, items.count), palette: palette)
                                Spacer()
                            }

                            GlassSegmentedPicker(
                                options: DepositHistoryFilter.allCases,
                                selection: $historyFilter
                            ) { languageManager.tr($0.titleKey) }

                            if depositsStore.isLoading && depositsStore.deposits.isEmpty {
                                ProgressView()
                                    .tint(palette.accent)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 24)
                            } else if items.isEmpty {
                                Text(languageManager.tr(.depositsHistoryEmpty))
                                    .font(TradeTypography.label)
                                    .foregroundStyle(palette.mutedText)
                                    .padding(.vertical, 12)
                            } else {
                                VStack(spacing: 0) {
                                    ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                                        let account = item.accountId.flatMap { accountMap[$0] }
                                        historyRow(item, account: account, palette: palette)
                                            .onAppear {
                                                if item.id == items.last?.id, depositsStore.hasMore {
                                                    Task {
                                                        await depositsStore.loadMore(accountId: accountsStore.activeAccountId)
                                                    }
                                                }
                                            }

                                        if index < items.count - 1 {
                                            Divider().overlay(palette.divider)
                                        }
                                    }

                                    if depositsStore.isLoadingMore {
                                        ProgressView()
                                            .tint(palette.accent)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 12)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 20)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle(languageManager.tr(.depositsTitle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(languageManager.tr(.commonDone)) {
                        dismiss()
                    }
                }
            }
        }
        .task {
            await depositsStore.loadDeposits(accountId: accountsStore.activeAccountId)
        }
    }

    private func summaryStrip(palette: TradeBookTheme.Palette) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(languageManager.tr(.depositsSummaryNet))
                    .font(TradeTypography.label)
                    .foregroundStyle(palette.mutedText)
                Text(TradeFormatters.currency(depositsStore.totalAmount))
                    .font(TradeTypography.heroNumber)
                    .foregroundStyle(palette.primaryText)
            }

            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(languageManager.tr(.depositsSummaryDeposited))
                        .font(TradeTypography.caption)
                        .foregroundStyle(palette.mutedText)
                    Text("+\(TradeFormatters.currency(depositsStore.totalDeposited))")
                        .font(TradeTypography.numericValue)
                        .foregroundStyle(palette.accent)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                VStack(alignment: .leading, spacing: 2) {
                    Text(languageManager.tr(.depositsSummaryWithdrawn))
                        .font(TradeTypography.caption)
                        .foregroundStyle(palette.mutedText)
                    Text("-\(TradeFormatters.currency(depositsStore.totalWithdrawn))")
                        .font(TradeTypography.numericValue)
                        .foregroundStyle(Color(hex: 0xFB7185))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func accountPicker(palette: TradeBookTheme.Palette) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(languageManager.tr(.depositsFormAccount))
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

                    Text(selectedAccount?.name ?? languageManager.tr(.depositsFormSelectAccount))
                        .font(TradeTypography.bodyMedium)
                        .foregroundStyle(palette.primaryText)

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

    private func historyRow(
        _ item: Deposit,
        account: TradingAccount?,
        palette: TradeBookTheme.Palette
    ) -> some View {
        let isWithdraw = item.isWithdrawal
        let color = isWithdraw ? Color(hex: 0xFB7185) : palette.accent

        return HStack(spacing: 12) {
            Image(systemName: isWithdraw ? "arrow.up.right" : "arrow.down.left")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(color)
                .frame(width: 32, height: 32)
                .background(
                    isWithdraw ? Color(hex: 0xF43F5E).opacity(0.14) : palette.accentSoftBackground,
                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(item.note?.isEmpty == false ? item.note! : languageManager.tr(isWithdraw ? .depositsHistoryDefaultWithdraw : .depositsHistoryDefaultDeposit))
                    .font(TradeTypography.bodyMedium)
                    .foregroundStyle(palette.primaryText)
                    .lineLimit(1)

                HStack(spacing: 5) {
                    Text(TradeDateFormatter.display(item.depositDate, locale: languageManager.locale))
                    if let account {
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

            Spacer()

            Text(TradeFormatters.signedCurrency(item.amount))
                .font(TradeTypography.numericValue)
                .foregroundStyle(color)

            Button(languageManager.tr(.depositsHistoryDeleteA11y), systemImage: "trash") {
                Task {
                    try? await depositsStore.deleteDeposit(id: item.id)
                    await depositsStore.loadDeposits(accountId: accountsStore.activeAccountId)
                    await onChanged()
                }
            }
            .labelStyle(.iconOnly)
            .font(.system(size: 12))
            .foregroundStyle(palette.mutedText)
            .buttonStyle(.plain)
        }
        .padding(.vertical, 10)
    }

    private func sectionTitle(_ title: String, palette: TradeBookTheme.Palette) -> some View {
        Text(title)
            .font(TradeTypography.sectionHeader)
            .textCase(.uppercase)
            .tracking(0.6)
            .foregroundStyle(palette.mutedText)
    }

    private func submit() async {
        let normalized = amountText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: ",", with: ".")
        guard let amount = Double(normalized), amount > 0 else {
            errorMessage = languageManager.tr(.depositsFormErrorInvalidAmount)
            return
        }

        errorMessage = nil
        isSaving = true
        defer { isSaving = false }

        do {
            try await depositsStore.createOperation(
                type: operationType,
                amount: amount,
                date: operationDate,
                note: note.trimmingCharacters(in: .whitespacesAndNewlines),
                accountId: selectedAccountId
            )
            amountText = ""
            note = ""
            await depositsStore.loadDeposits(accountId: accountsStore.activeAccountId)
            await onChanged()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
