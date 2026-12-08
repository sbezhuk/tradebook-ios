import SwiftUI

enum MainTab: String, CaseIterable, Identifiable {
    case insights
    case overview
    case trades
    case calendar
    case profile

    var id: String { rawValue }

    var title: String {
        switch self {
        case .insights: return "Аналітика"
        case .overview: return "Огляд"
        case .trades: return "Журнал"
        case .calendar: return "Календар"
        case .profile: return "Профіль"
        }
    }

    var systemImage: String {
        switch self {
        case .insights: return "chart.bar.xaxis"
        case .overview: return "square.grid.2x2"
        case .trades: return "arrow.left.arrow.right"
        case .calendar: return "calendar"
        case .profile: return "person.crop.circle"
        }
    }
}

struct MainTabView: View {
    @Environment(\.colorScheme) private var colorScheme
    let user: User
    @Bindable var themeManager: ThemeManager
    let onLogout: () -> Void

    @State private var selectedTab: MainTab = .insights
    @State private var accountsStore = AccountsStore()
    @State private var tradesStore = TradesStore()
    @State private var analyticsStore = AnalyticsStore()
    @State private var depositsStore = DepositsStore()
    @State private var isAccountsSheetPresented = false
    @State private var isDepositsSheetPresented = false

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)

        TabView(selection: $selectedTab) {
            Tab(MainTab.insights.title, systemImage: MainTab.insights.systemImage, value: .insights) {
                InsightsView(
                    accountsStore: accountsStore,
                    analyticsStore: analyticsStore,
                    onOpenAccounts: { isAccountsSheetPresented = true }
                )
            }

            Tab(MainTab.overview.title, systemImage: MainTab.overview.systemImage, value: .overview) {
                OverviewView(
                    accountsStore: accountsStore,
                    analyticsStore: analyticsStore,
                    tradesStore: tradesStore,
                    onOpenAccounts: { isAccountsSheetPresented = true },
                    onOpenDeposits: { isDepositsSheetPresented = true },
                    onSeeAllTrades: { selectedTab = .trades }
                )
            }

            Tab(MainTab.trades.title, systemImage: MainTab.trades.systemImage, value: .trades) {
                TradesJournalView(
                    accountsStore: accountsStore,
                    tradesStore: tradesStore,
                    onOpenAccounts: { isAccountsSheetPresented = true }
                )
            }
            .badge(accountsStore.displayedOpenTradesCount)

            Tab(MainTab.calendar.title, systemImage: MainTab.calendar.systemImage, value: .calendar) {
                PnlCalendarView(
                    accountsStore: accountsStore,
                    analyticsStore: analyticsStore,
                    tradesStore: tradesStore,
                    onOpenAccounts: { isAccountsSheetPresented = true }
                )
            }

            Tab(MainTab.profile.title, systemImage: MainTab.profile.systemImage, value: .profile) {
                ProfileSettingsView(
                    user: user,
                    themeManager: themeManager,
                    accountsStore: accountsStore,
                    onOpenAccounts: { isAccountsSheetPresented = true },
                    onOpenDeposits: { isDepositsSheetPresented = true },
                    onLogout: {
                        depositsStore.reset()
                        analyticsStore.reset()
                        tradesStore.reset()
                        accountsStore.reset()
                        onLogout()
                    }
                )
            }
        }
        .tint(palette.accent)
        .sheet(isPresented: $isAccountsSheetPresented) {
            AccountsSheetView(accountsStore: accountsStore)
        }
        .sheet(isPresented: $isDepositsSheetPresented) {
            DepositsSheetView(
                accountsStore: accountsStore,
                depositsStore: depositsStore,
                onChanged: {
                    await accountsStore.loadAccounts()
                    await analyticsStore.loadAnalytics(accountId: accountsStore.activeAccountId)
                }
            )
        }
        .task {
            await accountsStore.loadAccounts()
        }
    }
}

private struct ModuleStubView: View {
    @Environment(\.colorScheme) private var colorScheme

    let title: String
    let subtitle: String
    let systemImage: String
    let accountsStore: AccountsStore
    let onOpenAccounts: () -> Void

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)

        ZStack {
            AuthBackgroundView()

            ScrollView {
                VStack(spacing: 18) {
                    // Top bar with Account Switcher
                    HStack {
                        AccountSwitcherPill(accountsStore: accountsStore, onTap: onOpenAccounts)
                        Spacer()
                        Button {
                            Task {
                                await accountsStore.loadAccounts()
                            }
                        } label: {
                            Image(systemName: "arrow.clockwise")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(palette.secondaryText)
                                .frame(width: 36, height: 36)
                                .background(palette.glassSurface, in: Circle())
                                .overlay {
                                    Circle().strokeBorder(palette.glassBorder, lineWidth: 1)
                                }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Оновити рахунки")
                    }

                    // Account Summary Card
                    AccountSummaryCard(accountsStore: accountsStore, onTapAccounts: onOpenAccounts)

                    // Module Placeholder Card
                    GlassPanel(cornerRadius: 24) {
                        VStack(spacing: 14) {
                            Image(systemName: systemImage)
                                .font(.largeTitle)
                                .foregroundStyle(palette.accent)
                                .frame(width: 60, height: 60)
                                .background(palette.accentSoftBackground, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                            Text(title)
                                .font(.title3.weight(.bold))
                                .foregroundStyle(palette.primaryText)

                            Text(subtitle)
                                .font(.subheadline)
                                .foregroundStyle(palette.secondaryText)
                                .multilineTextAlignment(.center)

                            Text("Буде додано на наступному етапі")
                                .font(.caption.weight(.medium))
                                .foregroundStyle(palette.accent)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(palette.accentSoftBackground, in: Capsule())
                        }
                        .frame(maxWidth: .infinity)
                        .padding(28)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .refreshable {
                await accountsStore.loadAccounts()
            }
        }
    }
}

private struct AccountSummaryCard: View {
    @Environment(\.colorScheme) private var colorScheme
    let accountsStore: AccountsStore
    let onTapAccounts: () -> Void

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)
        let isPositive = accountsStore.displayedPnl >= 0

        GlassPanel(cornerRadius: 22) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(accountsStore.activeAccount?.name ?? "Загальний баланс (всі рахунки)")
                            .font(.caption.weight(.medium))
                            .foregroundStyle(palette.secondaryText)

                        Text(formatCurrency(accountsStore.displayedBalance))
                            .font(.title.weight(.bold).monospacedDigit())
                            .foregroundStyle(palette.primaryText)
                    }

                    Spacer()

                    Button(action: onTapAccounts) {
                        Label("Рахунки", systemImage: "slider.horizontal.3")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(palette.accent)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(palette.accentSoftBackground, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }

                HStack(spacing: 16) {
                    metricItem(
                        label: "Загальний PnL",
                        value: formatSignedCurrency(accountsStore.displayedPnl),
                        valueColor: isPositive ? Color(hex: 0x34D399) : Color(hex: 0xFB7185),
                        palette: palette
                    )

                    metricItem(
                        label: "Депозити",
                        value: formatCurrency(accountsStore.displayedDeposits),
                        valueColor: palette.primaryText,
                        palette: palette
                    )

                    metricItem(
                        label: "Угод",
                        value: "\(accountsStore.displayedTradesCount)",
                        valueColor: palette.primaryText,
                        palette: palette
                    )
                }
            }
            .padding(18)
        }
    }

    private func metricItem(
        label: String,
        value: String,
        valueColor: Color,
        palette: TradeBookTheme.Palette
    ) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(palette.mutedText)
            Text(value)
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(valueColor)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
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
        return "\(prefix)\(formatCurrency(abs(value)))"
    }
}

private struct ProfileSettingsView: View {
    @Environment(\.colorScheme) private var colorScheme
    let user: User
    @Bindable var themeManager: ThemeManager
    let accountsStore: AccountsStore
    let onOpenAccounts: () -> Void
    let onOpenDeposits: () -> Void
    let onLogout: () -> Void

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)

        ZStack {
            AuthBackgroundView()

            ScrollView {
                VStack(spacing: 16) {
                    // User Profile Header
                    GlassPanel(cornerRadius: 24) {
                        HStack(spacing: 14) {
                            Text(String(user.username.prefix(2)).uppercased())
                                .font(.headline.weight(.bold))
                                .foregroundStyle(palette.accentText)
                                .frame(width: 50, height: 50)
                                .background(palette.accent, in: Circle())

                            VStack(alignment: .leading, spacing: 3) {
                                Text(user.username)
                                    .font(.headline.weight(.bold))
                                    .foregroundStyle(palette.primaryText)
                                Text(user.email)
                                    .font(.caption)
                                    .foregroundStyle(palette.secondaryText)
                            }

                            Spacer()
                        }
                        .padding(18)
                    }

                    // Theme & Accounts
                    GlassPanel(cornerRadius: 24) {
                        VStack(spacing: 16) {
                            HStack {
                                Label("Тема оформлення", systemImage: "paintbrush")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(palette.primaryText)
                                Spacer()
                                ThemePillSwitcher(themeManager: themeManager)
                            }

                            Divider().overlay(palette.divider)

                            Button(action: onOpenAccounts) {
                                HStack {
                                    Label("Торгові рахунки (\(accountsStore.accounts.count))", systemImage: "briefcase")
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(palette.primaryText)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(palette.mutedText)
                                }
                            }
                            .buttonStyle(.plain)

                            Divider().overlay(palette.divider)

                            Button(action: onOpenDeposits) {
                                HStack {
                                    Label("Депозити та виведення", systemImage: "wallet.bifold")
                                        .font(.subheadline.weight(.medium))
                                        .foregroundStyle(palette.primaryText)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(palette.mutedText)
                                }
                            }
                            .buttonStyle(.plain)

                            Divider().overlay(palette.divider)

                            HStack {
                                Label("API Сервер", systemImage: "server.rack")
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(palette.primaryText)
                                Spacer()
                                Text(APIConfig.baseURL.host() ?? "63.177.70.251")
                                    .font(.caption.monospaced())
                                    .foregroundStyle(palette.mutedText)
                            }
                        }
                        .padding(18)
                    }

                    Button(action: onLogout) {
                        Label("Вийти з акаунту", systemImage: "rectangle.portrait.and.arrow.right")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(palette.errorText)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(palette.errorBackground, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(palette.errorBorder, lineWidth: 1)
                            }
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 16)
            }
        }
    }
}
