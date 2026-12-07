import SwiftUI

struct AccountsSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

    let accountsStore: AccountsStore

    @State private var isCreatingAccount = false
    @State private var editingAccount: TradingAccount?
    @State private var accountToDelete: TradingAccount?
    @State private var accountToClear: TradingAccount?
    @State private var actionError: String?
    @State private var actionInfo: String?

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)

        NavigationStack {
            ZStack {
                AuthBackgroundView()

                ScrollView {
                    VStack(spacing: 14) {
                        if let actionError {
                            StatusBanner(kind: .error, message: actionError)
                        }
                        if let actionInfo {
                            StatusBanner(kind: .success, message: actionInfo)
                        }

                        // "All Accounts" option
                        Button {
                            accountsStore.selectAccount(nil)
                            dismiss()
                        } label: {
                            GlassPanel(cornerRadius: 20) {
                                HStack(spacing: 12) {
                                    Image(systemName: "square.stack.3d.up.fill")
                                        .font(.title3)
                                        .foregroundStyle(palette.accent)
                                        .frame(width: 40, height: 40)
                                        .background(palette.accentSoftBackground, in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                                    VStack(alignment: .leading, spacing: 3) {
                                        Text("Всі рахунки")
                                            .font(.subheadline.weight(.bold))
                                            .foregroundStyle(palette.primaryText)
                                        Text("Сумарна статистика (\(accountsStore.accounts.count))")
                                            .font(.caption)
                                            .foregroundStyle(palette.mutedText)
                                    }

                                    Spacer()

                                    let totalBalance = accountsStore.accounts.reduce(0) { $0 + $1.currentBalance }
                                    Text(formatCurrency(totalBalance))
                                        .font(.subheadline.weight(.bold).monospacedDigit())
                                        .foregroundStyle(palette.primaryText)

                                    if accountsStore.activeAccountId == nil {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(palette.accent)
                                    }
                                }
                                .padding(16)
                            }
                        }
                        .buttonStyle(.plain)

                        // Individual Accounts
                        ForEach(accountsStore.accounts) { account in
                            accountCard(account, palette: palette)
                        }

                        Button {
                            isCreatingAccount = true
                        } label: {
                            Label("Додати рахунок", systemImage: "plus")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(palette.accentText)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(palette.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 6)
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Торгові рахунки")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") {
                        dismiss()
                    }
                }
            }
            .sheet(isPresented: $isCreatingAccount) {
                AccountFormSheet(accountsStore: accountsStore)
            }
            .sheet(item: $editingAccount) { account in
                AccountFormSheet(accountsStore: accountsStore, editingAccount: account)
            }
            .confirmationDialog(
                "Очистити угоди рахунку?",
                isPresented: Binding(
                    get: { accountToClear != nil },
                    set: { if !$0 { accountToClear = nil } }
                ),
                presenting: accountToClear
            ) { account in
                Button("Видалити всі угоди (\(account.tradesCount))", role: .destructive) {
                    Task {
                        await clearTrades(for: account)
                    }
                }
                Button("Скасувати", role: .cancel) {}
            } message: { account in
                Text("Усі угоди рахунку «\(account.name)» будуть видалені безповоротно.")
            }
            .confirmationDialog(
                "Видалити рахунок?",
                isPresented: Binding(
                    get: { accountToDelete != nil },
                    set: { if !$0 { accountToDelete = nil } }
                ),
                presenting: accountToDelete
            ) { account in
                Button("Видалити рахунок і його дані", role: .destructive) {
                    Task {
                        await deleteAccount(account, deleteData: true)
                    }
                }
                Button("Видалити лише рахунок", role: .destructive) {
                    Task {
                        await deleteAccount(account, deleteData: false)
                    }
                }
                Button("Скасувати", role: .cancel) {}
            } message: { account in
                Text("Оберіть, що зробити з угодами та депозитами рахунку «\(account.name)».")
            }
        }
    }

    private func accountCard(_ account: TradingAccount, palette: TradeBookTheme.Palette) -> some View {
        let isSelected = accountsStore.activeAccountId == account.id
        let badgeColor = Color(hexString: account.color)
        let isPositive = account.totalPnl >= 0

        return GlassPanel(cornerRadius: 20) {
            VStack(spacing: 12) {
                Button {
                    accountsStore.selectAccount(account.id)
                    dismiss()
                } label: {
                    HStack(spacing: 12) {
                        Circle()
                            .fill(badgeColor)
                            .frame(width: 12, height: 12)

                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 6) {
                                Text(account.name)
                                    .font(.subheadline.weight(.bold))
                                    .foregroundStyle(palette.primaryText)

                                if account.isDefault {
                                    Text("Основний")
                                        .font(.caption2.weight(.semibold))
                                        .foregroundStyle(palette.accent)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(palette.accentSoftBackground, in: Capsule())
                                }
                            }

                            Text("\(account.platformDisplay) • \(account.accountTypeDisplay) • \(account.tradesCount) угод")
                                .font(.caption)
                                .foregroundStyle(palette.mutedText)
                        }

                        Spacer()

                        VStack(alignment: .trailing, spacing: 2) {
                            Text(formatCurrency(account.currentBalance))
                                .font(.subheadline.weight(.bold).monospacedDigit())
                                .foregroundStyle(palette.primaryText)

                            Text(formatSignedCurrency(account.totalPnl))
                                .font(.caption.weight(.semibold).monospacedDigit())
                                .foregroundStyle(isPositive ? Color(hex: 0x34D399) : Color(hex: 0xFB7185))
                        }

                        if isSelected {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(palette.accent)
                        }
                    }
                }
                .buttonStyle(.plain)

                Divider()
                    .overlay(palette.divider)

                HStack(spacing: 16) {
                    Button {
                        editingAccount = account
                    } label: {
                        Label("Редагувати", systemImage: "pencil")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(palette.secondaryText)
                    }
                    .buttonStyle(.plain)

                    if account.tradesCount > 0 {
                        Button {
                            accountToClear = account
                        } label: {
                            Label("Очистити угоди", systemImage: "eraser")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(palette.secondaryText)
                        }
                        .buttonStyle(.plain)
                    }

                    Spacer()

                    if accountsStore.accounts.count > 1 {
                        Button {
                            accountToDelete = account
                        } label: {
                            Label("Видалити", systemImage: "trash")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(palette.errorText)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(16)
        }
    }

    private func clearTrades(for account: TradingAccount) async {
        actionError = nil
        actionInfo = nil
        do {
            let deleted = try await accountsStore.clearAccountTrades(id: account.id)
            actionInfo = "Видалено угод: \(deleted)"
        } catch {
            actionError = error.localizedDescription
        }
    }

    private func deleteAccount(_ account: TradingAccount, deleteData: Bool) async {
        actionError = nil
        actionInfo = nil
        do {
            try await accountsStore.deleteAccount(id: account.id, deleteData: deleteData)
            actionInfo = "Рахунок «\(account.name)» видалено"
        } catch {
            actionError = error.localizedDescription
        }
    }

    private func formatCurrency(_ value: Double) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        formatter.currencySymbol = "$"
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2
        return formatter.string(from: NSNumber(value: value)) ?? String(format: "$%.2f", value)
    }

    private func formatSignedCurrency(_ value: Double) -> String {
        let prefix = value >= 0 ? "+" : "-"
        let absFormatted = formatCurrency(abs(value))
        return "\(prefix)\(absFormatted)"
    }
}
