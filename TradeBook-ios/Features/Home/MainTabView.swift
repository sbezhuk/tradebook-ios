import SwiftUI

enum MainTab: String, CaseIterable, Identifiable {
    case insights
    case overview
    case trades
    case calendar
    case profile

    var id: String { rawValue }

    var titleKey: L10n.Key {
        switch self {
        case .insights: return .tabInsights
        case .overview: return .tabOverview
        case .trades: return .tabTrades
        case .calendar: return .tabCalendar
        case .profile: return .tabProfile
        }
    }

    var title: String {
        L10n.tr(titleKey)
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
    @Environment(LanguageManager.self) private var languageManager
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
            Tab(languageManager.tr(MainTab.insights.titleKey), systemImage: MainTab.insights.systemImage, value: .insights) {
                InsightsView(
                    accountsStore: accountsStore,
                    analyticsStore: analyticsStore,
                    tradesStore: tradesStore,
                    onOpenAccounts: { isAccountsSheetPresented = true }
                )
            }

            Tab(languageManager.tr(MainTab.overview.titleKey), systemImage: MainTab.overview.systemImage, value: .overview) {
                OverviewView(
                    accountsStore: accountsStore,
                    analyticsStore: analyticsStore,
                    tradesStore: tradesStore,
                    onOpenAccounts: { isAccountsSheetPresented = true },
                    onOpenDeposits: { isDepositsSheetPresented = true },
                    onSeeAllTrades: { selectedTab = .trades }
                )
            }

            Tab(languageManager.tr(MainTab.trades.titleKey), systemImage: MainTab.trades.systemImage, value: .trades) {
                TradesJournalView(
                    accountsStore: accountsStore,
                    tradesStore: tradesStore,
                    onOpenAccounts: { isAccountsSheetPresented = true }
                )
            }
            .badge(accountsStore.displayedOpenTradesCount)

            Tab(languageManager.tr(MainTab.calendar.titleKey), systemImage: MainTab.calendar.systemImage, value: .calendar) {
                PnlCalendarView(
                    accountsStore: accountsStore,
                    analyticsStore: analyticsStore,
                    tradesStore: tradesStore,
                    onOpenAccounts: { isAccountsSheetPresented = true }
                )
            }

            Tab(languageManager.tr(MainTab.profile.titleKey), systemImage: MainTab.profile.systemImage, value: .profile) {
                ProfileSettingsView(
                    user: user,
                    themeManager: themeManager,
                    accountsStore: accountsStore,
                    analyticsStore: analyticsStore,
                    tradesStore: tradesStore,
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
