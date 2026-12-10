import SwiftUI

struct AccountsSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(LanguageManager.self) private var languageManager

    let accountsStore: AccountsStore

    @State private var isCreatingAccount = false
    @State private var editingAccount: TradingAccount?
    @State private var accountToDelete: TradingAccount?
    @State private var accountToClear: TradingAccount?
    @State private var actionError: String?
    @State private var actionInfo: String?

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)
        let totalBalance = accountsStore.accounts.reduce(0) { $0 + $1.currentBalance }

        NavigationStack {
            ZStack {
                AuthBackgroundView()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        if let actionError {
                            StatusBanner(kind: .error, message: actionError)
                        }
                        if let actionInfo {
                            StatusBanner(kind: .success, message: actionInfo)
                        }

                        // "All Accounts" Row
                        Button {
                            accountsStore.selectAccount(nil)
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "square.stack.3d.up.fill")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(palette.accent)
                                    .frame(width: 38, height: 38)
                                    .background(palette.accentSoftBackground, in: RoundedRectangle(cornerRadius: 11, style: .continuous))

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(languageManager.tr(.accountsAll))
                                        .font(TradeTypography.symbol)
                                        .foregroundStyle(palette.primaryText)
                                    Text(languageManager.tr(.accountsTotalStats, accountsStore.accounts.count))
                                        .font(TradeTypography.caption)
                                        .foregroundStyle(palette.mutedText)
                                }

                                Spacer()

                                Text(TradeFormatters.currency(totalBalance))
                                    .font(TradeTypography.numericValue)
                                    .foregroundStyle(palette.primaryText)

                                if accountsStore.activeAccountId == nil {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 16))
                                        .foregroundStyle(palette.accent)
                                }
                            }
                            .padding(.vertical, 6)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        Divider().overlay(palette.divider)

                        Text(languageManager.tr(.accountsSectionList))
                            .font(TradeTypography.sectionHeader)
                            .textCase(.uppercase)
                            .tracking(0.6)
                            .foregroundStyle(palette.mutedText)

                        VStack(spacing: 0) {
                            ForEach(Array(accountsStore.accounts.enumerated()), id: \.element.id) { index, account in
                                accountRow(account, palette: palette)
                                    .onAppear {
                                        if account.id == accountsStore.accounts.last?.id, accountsStore.hasMore {
                                            Task {
                                                await accountsStore.loadMore()
                                            }
                                        }
                                    }

                                if index < accountsStore.accounts.count - 1 {
                                    Divider().overlay(palette.divider)
                                }
                            }

                            if accountsStore.isLoadingMore {
                                ProgressView()
                                    .tint(palette.accent)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                            }
                        }

                        Button {
                            isCreatingAccount = true
                        } label: {
                            Label(languageManager.tr(.accountsAdd), systemImage: "plus")
                                .font(TradeTypography.bodyMedium.weight(.bold))
                                .foregroundStyle(palette.accentText)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(palette.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 6)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 20)
                }
            }
            .navigationTitle(languageManager.tr(.accountsTitle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(languageManager.tr(.commonDone)) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(languageManager.tr(.commonAdd), systemImage: "plus") {
                        isCreatingAccount = true
                    }
                    .tint(palette.accent)
                }
            }
            .sheet(isPresented: $isCreatingAccount) {
                AccountFormSheet(accountsStore: accountsStore)
            }
            .sheet(item: $editingAccount) { account in
                AccountFormSheet(accountsStore: accountsStore, editingAccount: account)
            }
            .confirmationDialog(
                languageManager.tr(.accountsClearDialogTitle),
                isPresented: Binding(
                    get: { accountToClear != nil },
                    set: { if !$0 { accountToClear = nil } }
                ),
                presenting: accountToClear
            ) { account in
                Button(languageManager.tr(.accountsClearDialogConfirm, account.tradesCount), role: .destructive) {
                    Task {
                        await clearTrades(for: account)
                    }
                }
                Button(languageManager.tr(.commonCancel), role: .cancel) {}
            } message: { account in
                Text(languageManager.tr(.accountsClearDialogMessage, account.name))
            }
            .confirmationDialog(
                languageManager.tr(.accountsDeleteDialogTitle),
                isPresented: Binding(
                    get: { accountToDelete != nil },
                    set: { if !$0 { accountToDelete = nil } }
                ),
                presenting: accountToDelete
            ) { account in
                Button(languageManager.tr(.accountsDeleteDialogWithData), role: .destructive) {
                    Task {
                        await deleteAccount(account, deleteData: true)
                    }
                }
                Button(languageManager.tr(.accountsDeleteDialogAccountOnly), role: .destructive) {
                    Task {
                        await deleteAccount(account, deleteData: false)
                    }
                }
                Button(languageManager.tr(.commonCancel), role: .cancel) {}
            } message: { account in
                Text(languageManager.tr(.accountsDeleteDialogMessage, account.name))
            }
        }
    }

    private func accountRow(_ account: TradingAccount, palette: TradeBookTheme.Palette) -> some View {
        let isSelected = accountsStore.activeAccountId == account.id
        let badgeColor = Color(hexString: account.color)
        let isPositive = account.totalPnl >= 0
        let pnlColor = isPositive ? palette.accent : Color(hex: 0xFB7185)

        return VStack(alignment: .leading, spacing: 10) {
            Button {
                accountsStore.selectAccount(account.id)
                dismiss()
            } label: {
                HStack(spacing: 12) {
                    Circle()
                        .fill(badgeColor)
                        .frame(width: 11, height: 11)

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 6) {
                            Text(account.name)
                                .font(TradeTypography.symbol)
                                .foregroundStyle(palette.primaryText)

                            if account.isDefault {
                                Text(languageManager.tr(.accountsDefaultBadge))
                                    .font(TradeTypography.badge)
                                    .foregroundStyle(palette.accent)
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(palette.accentSoftBackground, in: Capsule())
                            }
                        }

                        Text(languageManager.tr(.accountsRowMeta, account.platformDisplay, account.accountTypeDisplay, account.tradesCount))
                            .font(TradeTypography.caption)
                            .foregroundStyle(palette.mutedText)
                    }

                    Spacer(minLength: 8)

                    VStack(alignment: .trailing, spacing: 2) {
                        Text(TradeFormatters.currency(account.currentBalance))
                            .font(TradeTypography.numericValue)
                            .foregroundStyle(palette.primaryText)

                        Text(TradeFormatters.signedCurrency(account.totalPnl))
                            .font(TradeTypography.numericCaption)
                            .foregroundStyle(pnlColor)
                    }

                    if isSelected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 16))
                            .foregroundStyle(palette.accent)
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            HStack(spacing: 14) {
                Button {
                    editingAccount = account
                } label: {
                    Label(languageManager.tr(.commonEdit), systemImage: "pencil")
                        .font(TradeTypography.caption)
                        .foregroundStyle(palette.secondaryText)
                }
                .buttonStyle(.plain)

                if account.tradesCount > 0 {
                    Button {
                        accountToClear = account
                    } label: {
                        Label(languageManager.tr(.accountsClearTrades), systemImage: "eraser")
                            .font(TradeTypography.caption)
                            .foregroundStyle(palette.secondaryText)
                    }
                    .buttonStyle(.plain)
                }

                Spacer()

                if accountsStore.accounts.count > 1 {
                    Button {
                        accountToDelete = account
                    } label: {
                        Label(languageManager.tr(.commonDelete), systemImage: "trash")
                            .font(TradeTypography.caption)
                            .foregroundStyle(palette.errorText)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.leading, 23)
        }
        .padding(.vertical, 14)
    }

    private func clearTrades(for account: TradingAccount) async {
        actionError = nil
        actionInfo = nil
        do {
            let deleted = try await accountsStore.clearAccountTrades(id: account.id)
            actionInfo = languageManager.tr(.accountsInfoClearedTrades, deleted)
        } catch {
            actionError = error.localizedDescription
        }
    }

    private func deleteAccount(_ account: TradingAccount, deleteData: Bool) async {
        actionError = nil
        actionInfo = nil
        do {
            try await accountsStore.deleteAccount(id: account.id, deleteData: deleteData)
            actionInfo = languageManager.tr(.accountsInfoDeleted, account.name)
        } catch {
            actionError = error.localizedDescription
        }
    }
}
