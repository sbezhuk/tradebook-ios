import Foundation
import Testing
@testable import TradeBook_ios

struct TradeBook_iosTests {
    @Test func decodesDirectAuthLoginResult() throws {
        let json = """
        {
          "access_token": "jwt.token.value",
          "token_type": "bearer",
          "user": {
            "id": 1,
            "email": "trader@tradebook.app",
            "username": "trader",
            "created_at": "2026-01-01T00:00:00Z"
          }
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let result = try decoder.decode(LoginResult.self, from: json)

        guard case .authenticated(let auth) = result else {
            Issue.record("Expected authenticated result")
            return
        }
        #expect(auth.accessToken == "jwt.token.value")
        #expect(auth.user.username == "trader")
    }

    @Test func decodesOtpRequiredLoginResult() throws {
        let json = """
        {
          "otp_required": true,
          "temp_token": "temp.jwt.token",
          "email_masked": "t***@gmail.com",
          "message": "Код підтвердження надіслано на вашу пошту"
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let result = try decoder.decode(LoginResult.self, from: json)

        guard case .otpRequired(let otp) = result else {
            Issue.record("Expected otpRequired result")
            return
        }
        #expect(otp.otpRequired == true)
        #expect(otp.tempToken == "temp.jwt.token")
        #expect(otp.emailMasked == "t***@gmail.com")
    }

    @MainActor
    @Test func viewModelValidatesRegistrationPasswordLength() async {
        let store = AuthStore(authService: MockAuthService())
        let viewModel = AuthViewModel(authStore: store)
        viewModel.switchMode(register: true)
        viewModel.email = "alex@gmail.com"
        viewModel.username = "alex"
        viewModel.password = "123"

        await viewModel.submitForm()

        #expect(viewModel.step == .form)
        #expect(viewModel.errorMessage == L10n.tr(.authErrorPasswordMinLength))
    }

    @MainActor
    @Test func viewModelTransitionsToOtpOnLoginAndVerifies() async {
        let mock = MockAuthService()
        let store = AuthStore(authService: mock)
        let viewModel = AuthViewModel(authStore: store)

        viewModel.usernameOrEmail = "alex"
        viewModel.password = "secret123"
        await viewModel.submitForm()

        #expect(viewModel.step == .otp)
        #expect(viewModel.tempToken == "temp-123")
        #expect(viewModel.emailMasked == "a***@gmail.com")

        viewModel.applyPastedOtp("123456")
        #expect(viewModel.otpCode == "123456")

        await viewModel.submitOtp()
        #expect(store.isAuthenticated == true)
        #expect(store.currentUser?.username == "alex")
    }

    @Test func decodesAccountListResponse() throws {
        let json = """
        {
          "items": [
            {
              "id": 10,
              "user_id": 1,
              "name": "Hyperliquid Main",
              "platform": "HYPERLIQUID",
              "account_type": "FUTURES",
              "currency": "USD",
              "color": "#c49bff",
              "is_default": true,
              "created_at": "2026-01-01T00:00:00Z",
              "trades_count": 12,
              "open_trades": 2,
              "total_pnl": 450.5,
              "trade_pnl": 460.0,
              "funding_pnl": -9.5,
              "total_deposits": 1000.0,
              "current_balance": 1450.5
            }
          ],
          "total": 1
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let response = try decoder.decode(AccountListResponse.self, from: json)

        #expect(response.total == 1)
        #expect(response.items.first?.name == "Hyperliquid Main")
        #expect(response.items.first?.currentBalance == 1450.5)
        #expect(response.items.first?.platformDisplay == "Hyperliquid")
    }

    @MainActor
    @Test func accountsStoreAggregatesAndSwitchesAccounts() async {
        let mock = MockAccountService()
        let store = AccountsStore(accountService: mock)
        store.selectAccount(nil)

        await store.loadAccounts()

        #expect(store.accounts.count == 2)
        #expect(store.displayedBalance == 2500.0)
        #expect(store.displayedPnl == 300.0)
        #expect(store.displayedOpenTradesCount == 3)

        store.selectAccount(2)
        #expect(store.activeAccount?.name == "OKX Spot")
        #expect(store.displayedBalance == 1000.0)
        #expect(store.displayedOpenTradesCount == 1)
    }

    @Test func decodesTradeListResponseAndTags() throws {
        let json = """
        {
          "items": [
            {
              "id": 101,
              "user_id": 1,
              "account_id": 10,
              "symbol": "BTC/USDT",
              "market": "CRYPTO",
              "direction": "LONG",
              "status": "CLOSED",
              "entry_date": "2026-12-01T10:00:00Z",
              "exit_date": "2026-12-01T14:30:00Z",
              "entry_price": 95000.0,
              "exit_price": 96500.0,
              "quantity": 0.1,
              "stop_loss": 94000.0,
              "take_profit": 97000.0,
              "fees": 5.0,
              "funding": 0.0,
              "pnl": 145.0,
              "pnl_percentage": 1.53,
              "r_multiple": 1.45,
              "tags": "breakout, trend",
              "setup_notes": "Clean breakout",
              "post_trade_notes": null,
              "discipline_rating": 5,
              "followed_rules": true,
              "chart_url": null,
              "created_at": "2026-12-01T10:00:00Z",
              "updated_at": "2026-12-01T14:30:00Z"
            }
          ],
          "total": 1
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let response = try decoder.decode(TradeListResponse.self, from: json)

        #expect(response.total == 1)
        let trade = try #require(response.items.first)
        #expect(trade.symbol == "BTC/USDT")
        #expect(trade.isLong == true)
        #expect(trade.isClosed == true)
        #expect(trade.isPlanned == false)
        #expect(trade.tagList == ["breakout", "trend"])
        #expect(TradeDateFormatter.parse(trade.entryDate) != nil)
    }

    @Test func decodesPlannedTradeStatus() throws {
        let json = """
        {
          "id": 102,
          "user_id": 1,
          "account_id": 10,
          "symbol": "ETH/USDT",
          "market": "CRYPTO",
          "direction": "LONG",
          "status": "PLANNED",
          "entry_date": "2026-12-16T10:00:00Z",
          "exit_date": null,
          "entry_price": 3200.0,
          "exit_price": null,
          "quantity": 1.5,
          "stop_loss": 3100.0,
          "take_profit": 3500.0,
          "fees": 0.0,
          "funding": 0.0,
          "pnl": 0.0,
          "pnl_percentage": 0.0,
          "r_multiple": null,
          "tags": "limit",
          "setup_notes": "Limit buy at support",
          "post_trade_notes": null,
          "discipline_rating": 5,
          "followed_rules": true,
          "chart_url": null,
          "created_at": "2026-12-16T10:00:00Z",
          "updated_at": "2026-12-16T10:00:00Z"
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let trade = try decoder.decode(Trade.self, from: json)

        #expect(trade.isPlanned == true)
        #expect(trade.isOpen == false)
        #expect(trade.isClosed == false)
        #expect(trade.exitPrice == nil)
        #expect(trade.exitDate == nil)
        #expect(trade.rMultiple == nil)
        #expect(trade.pnl == 0.0)
        #expect(TradeStatus.planned.rawValue == "PLANNED")
        #expect(TradeStatus.allCases.contains(.planned))
    }

    @MainActor
    @Test func tradesStoreLoadsAndDeletesTrades() async throws {
        let mock = MockTradeService()
        let store = TradesStore(tradeService: mock)

        await store.loadTrades(accountId: nil)
        #expect(store.trades.count == 1)
        #expect(store.total == 1)

        try await store.deleteTrade(id: 101)
        #expect(store.trades.isEmpty)
        #expect(store.total == 0)
    }

    @Test func decodesAnalyticsResponse() throws {
        let json = """
        {
          "overall_total_pnl": 450.0,
          "overall_trade_pnl": 460.0,
          "overall_funding_pnl": -10.0,
          "overall_total_trades": 12,
          "total_deposits": 1000.0,
          "current_balance": 1450.0,
          "overall_deposit_growth_pct": 45.0,
          "selected_month": "2026-12",
          "available_months": [
            {
              "month": "2026-12",
              "label": "Грудень 2026",
              "trades_count": 5,
              "winning_trades": 4,
              "losing_trades": 1,
              "win_rate": 80.0,
              "total_pnl": 300.0,
              "profit_factor": 3.5,
              "deposits_amount": 0.0,
              "cumulative_deposits": 1000.0,
              "deposit_growth_pct": 30.0
            }
          ],
          "summary": {
            "total_trades": 5,
            "winning_trades": 4,
            "losing_trades": 1,
            "breakeven_trades": 0,
            "open_trades": 1,
            "win_rate": 80.0,
            "total_pnl": 300.0,
            "gross_profit": 350.0,
            "gross_loss": -50.0,
            "profit_factor": 7.0,
            "average_trade": 60.0,
            "average_win": 87.5,
            "average_loss": -50.0,
            "best_trade": 150.0,
            "worst_trade": -50.0,
            "max_consecutive_wins": 3,
            "max_consecutive_losses": 1,
            "rule_discipline_rate": 100.0,
            "period_deposits": 0.0,
            "period_cumulative_deposits": 1000.0,
            "period_deposit_growth_pct": 30.0
          },
          "equity_curve": [
            {
              "date": "2026-12-01T10:00:00Z",
              "trade_id": 101,
              "symbol": "BTC/USDT",
              "pnl": 150.0,
              "cumulative_pnl": 150.0
            }
          ],
          "balance_curve": [],
          "by_market": [],
          "by_direction": [],
          "by_tag": [],
          "by_symbol": [],
          "by_day_of_week": [],
          "daily_activity": []
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let analytics = try decoder.decode(AnalyticsResponse.self, from: json)

        #expect(analytics.currentBalance == 1450.0)
        #expect(analytics.summary.winRate == 80.0)
        #expect(analytics.availableMonths.first?.label == "Грудень 2026")
        #expect(analytics.equityCurve.count == 1)
    }

    @MainActor
    @Test func analyticsStoreLoadsAndResolvesMonthLabel() async {
        let store = AnalyticsStore(analyticsService: MockAnalyticsService())
        await store.loadAnalytics(accountId: nil)

        #expect(store.selectedMonth == "2026-12")
        #expect(store.activeMonthLabel(language: .uk) == "Грудень 2026")
        #expect(store.activeMonthLabel(language: .en) == "December 2026")

        await store.selectMonth("", accountId: nil)
        #expect(store.activeMonthLabel(language: .uk) == "Всі місяці")
        #expect(store.activeMonthLabel(language: .en) == "All Months")
    }

    @Test func calendarHelperBuildsAlignedMonthGridAndFormatsPnl() {
        let stats = CalendarDayStats(
            dateKey: "2026-12-08",
            pnl: 1250.0,
            tradesCount: 3,
            winningTrades: 2,
            losingTrades: 1,
            winRate: 66.7,
            grossProfit: 1400,
            grossLoss: 150
        )
        let slots = CalendarHelper.buildGrid(
            year: 2026,
            month: 12,
            statsByDate: ["2026-12-08": stats]
        )

        #expect(slots.count % 7 == 0)
        #expect(slots.compactMap(\.dayNumber).count == 31)
        let dec8 = slots.first { $0.dateKey == "2026-12-08" }
        #expect(dec8?.stats?.tradesCount == 3)
        #expect(CalendarHelper.formatCompactCellPnl(1250.0) == "+$1.2k")
        #expect(CalendarHelper.formatCompactCellPnl(-45.5) == "-$45.50")
        #expect(CalendarHelper.formatCompactCellPnl(0.0) == "$0")
        #expect(CalendarHelper.formatCompactCellPnl(-0.0) == "$0")
        #expect(CalendarHelper.formatCompactCellPnl(-0.001) == "$0")
        #expect(CalendarHelper.formatCompactCellPnl(0.004) == "$0")
        #expect(TradeFormatters.signedCurrency(0.0) == TradeFormatters.currency(0.0))
        #expect(TradeFormatters.signedCurrency(-0.001) == TradeFormatters.currency(0.0))
        #expect(!TradeFormatters.signedCurrency(-0.001).hasPrefix("-"))
        #expect(TradeFormatters.signedCurrency(12.34) == "+\(TradeFormatters.currency(12.34))")
        #expect(TradeFormatters.signedCurrency(-12.34) == "-\(TradeFormatters.currency(12.34))")
        #expect(CalendarHelper.monthTitle(year: 2026, month: 12, language: .uk) == "Грудень 2026")
        #expect(CalendarHelper.monthTitle(year: 2026, month: 12, language: .en) == "December 2026")
        #expect(CalendarHelper.localizedWeekdayName("Вівторок", language: .en) == "Tuesday")
        #expect(CalendarHelper.localizedWeekdayName("П'ятниця", language: .en) == "Friday")
        #expect(CalendarHelper.localizedWeekdayName("Wednesday", language: .uk) == "Середа")
    }

    @Test func calendarDailyStatsUsesLoadedMonthTradesWhenReadyAndDailyActivityWhileLoading() {
        let activity = [
            DailyActivityItem(
                date: "2026-12-06",
                tradesCount: 3,
                totalPnl: 24.18,
                winningTrades: 3,
                losingTrades: 0,
                breakevenTrades: 0,
                winRate: 100.0,
                profitFactor: 0,
                grossProfit: 24.18,
                grossLoss: 0,
                bestTrade: 15.0,
                worstTrade: 1.24,
                totalFees: 0,
                volume: 1000.0
            )
        ]
        let dec6Trade1 = Trade(
            id: 201, userId: 1, accountId: 10, symbol: "BTC/USDT",
            market: "CRYPTO", direction: "LONG", status: "CLOSED",
            entryDate: "2026-12-06T10:00:00Z", exitDate: "2026-12-06T12:00:00Z",
            entryPrice: 95000, exitPrice: 95500, quantity: 0.1,
            stopLoss: nil, takeProfit: nil, fees: 0, funding: 0,
            pnl: 12.94, pnlPercentage: 0.5, rMultiple: 1.0,
            tags: nil, setupNotes: nil, postTradeNotes: nil,
            disciplineRating: 5, followedRules: true, chartUrl: nil,
            createdAt: "2026-12-06T10:00:00Z", updatedAt: "2026-12-06T12:00:00Z"
        )
        let dec6Trade2 = Trade(
            id: 202, userId: 1, accountId: 10, symbol: "ETH/USDT",
            market: "CRYPTO", direction: "SHORT", status: "CLOSED",
            entryDate: "2026-12-06T13:00:00Z", exitDate: "2026-12-06T14:00:00Z",
            entryPrice: 3500, exitPrice: 3400, quantity: 1.0,
            stopLoss: nil, takeProfit: nil, fees: 0, funding: 0,
            pnl: 10.00, pnlPercentage: 2.8, rMultiple: 1.0,
            tags: nil, setupNotes: nil, postTradeNotes: nil,
            disciplineRating: 5, followedRules: true, chartUrl: nil,
            createdAt: "2026-12-06T13:00:00Z", updatedAt: "2026-12-06T14:00:00Z"
        )

        let loadingStats = CalendarHelper.buildDailyStatsMap(
            dailyActivity: activity,
            closedTradesForMonth: [],
            useTradesAsPrimary: false
        )
        #expect(loadingStats["2026-12-06"]?.pnl == 24.18)
        #expect(loadingStats["2026-12-06"]?.tradesCount == 3)

        let loadedStats = CalendarHelper.buildDailyStatsMap(
            dailyActivity: activity,
            closedTradesForMonth: [dec6Trade1, dec6Trade2],
            useTradesAsPrimary: true
        )
        #expect(abs((loadedStats["2026-12-06"]?.pnl ?? 0) - 22.94) < 0.0001)
        #expect(loadedStats["2026-12-06"]?.tradesCount == 2)
    }

    @MainActor
    @Test func tradesStoreFetchAllTradesPaginatesAndFiltersByMonth() async throws {
        let mock = PaginatedMockTradeService(totalTrades: 520)
        let store = TradesStore(tradeService: mock)

        let all = try await store.fetchAllTrades(accountId: 10, month: "2026-12")

        #expect(all.count == 520)
        #expect(mock.requestedMonths == ["2026-12", "2026-12"])
        #expect(mock.requestedSkips == [0, 500])
        #expect(store.trades.isEmpty)
    }

    @Test func allLocalizationKeysResolveInEnglishAndUkrainian() {
        for key in L10n.Key.allCases {
            let enValue = L10n.tr(key, language: .en)
            let ukValue = L10n.tr(key, language: .uk)
            #expect(!enValue.isEmpty, "Empty EN value for key: \(key.rawValue)")
            #expect(!ukValue.isEmpty, "Empty UK value for key: \(key.rawValue)")
            #expect(enValue != key.rawValue, "Missing EN translation for key: \(key.rawValue)")
            #expect(ukValue != key.rawValue, "Missing UK translation for key: \(key.rawValue)")
        }
    }

    @MainActor
    @Test func languageManagerSwitchesAppLanguageBetweenEnglishAndUkrainian() {
        let previous = L10n.currentLanguage
        defer { L10n.setCurrentLanguage(previous) }

        let manager = LanguageManager()
        manager.language = .uk
        #expect(manager.tr(.tabInsights) == "Аналітика")
        #expect(manager.tr(.profileLogout) == "Вийти з акаунту")
        #expect(MainTab.profile.title == "Профіль")
        #expect(TradeStatus.open.title == "Відкрита")
        #expect(TradeStatus.planned.title == "Запланована")
        #expect(APIError.invalidURL.errorDescription == "Некоректна адреса сервера")

        manager.language = .en
        #expect(manager.tr(.tabInsights) == "Analytics")
        #expect(manager.tr(.profileLogout) == "Sign Out")
        #expect(MainTab.profile.title == "Profile")
        #expect(TradeStatus.open.title == "Open")
        #expect(TradeStatus.planned.title == "Planned")
        #expect(APIError.invalidURL.errorDescription == "Invalid server URL")
    }

    @Test func decodesDepositListResponse() throws {
        let json = """
        {
          "items": [
            {
              "id": 1,
              "user_id": 1,
              "account_id": 10,
              "amount": 1000.0,
              "deposit_date": "2026-12-01T10:00:00Z",
              "note": "Initial deposit",
              "created_at": "2026-12-01T10:00:00Z",
              "type": "deposit"
            },
            {
              "id": 2,
              "user_id": 1,
              "account_id": 10,
              "amount": -250.0,
              "deposit_date": "2026-12-05T12:00:00Z",
              "note": "Profit withdrawal",
              "created_at": "2026-12-05T12:00:00Z",
              "type": "withdraw"
            }
          ],
          "total_amount": 750.0,
          "count": 2,
          "total_deposited": 1000.0,
          "total_withdrawn": 250.0
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let response = try decoder.decode(DepositListResponse.self, from: json)

        #expect(response.count == 2)
        #expect(response.totalAmount == 750.0)
        #expect(response.items[0].isWithdrawal == false)
        #expect(response.items[1].isWithdrawal == true)
    }

    @MainActor
    @Test func depositsStoreLoadsFiltersAndDeletes() async throws {
        let store = DepositsStore(depositService: MockDepositService())
        await store.loadDeposits(accountId: nil)

        #expect(store.deposits.count == 2)
        #expect(store.filteredDeposits(by: .deposits).count == 1)
        #expect(store.filteredDeposits(by: .withdrawals).count == 1)

        try await store.deleteDeposit(id: 1)
        #expect(store.deposits.count == 1)
    }

    @Test func psychologySummaryComputesDisciplineAndNotes() {
        let followedTrade = Trade(
            id: 1, userId: 1, accountId: 10, symbol: "BTC/USDT",
            market: "CRYPTO", direction: "LONG", status: "CLOSED",
            entryDate: "2026-12-01T10:00:00Z", exitDate: "2026-12-01T12:00:00Z",
            entryPrice: 95000, exitPrice: 96000, quantity: 0.1,
            stopLoss: nil, takeProfit: nil, fees: 0, funding: 0,
            pnl: 100, pnlPercentage: 1.0, rMultiple: 1.0,
            tags: nil, setupNotes: "Clean breakout", postTradeNotes: "Good exit",
            disciplineRating: 5, followedRules: true, chartUrl: nil,
            createdAt: "2026-12-01T10:00:00Z", updatedAt: "2026-12-01T12:00:00Z"
        )
        let brokenTrade = Trade(
            id: 2, userId: 1, accountId: 10, symbol: "ETH/USDT",
            market: "CRYPTO", direction: "SHORT", status: "CLOSED",
            entryDate: "2026-12-02T10:00:00Z", exitDate: "2026-12-02T11:00:00Z",
            entryPrice: 3500, exitPrice: 3550, quantity: 1,
            stopLoss: nil, takeProfit: nil, fees: 0, funding: 0,
            pnl: -50, pnlPercentage: -1.4, rMultiple: -1.0,
            tags: nil, setupNotes: nil, postTradeNotes: "FOMO entry",
            disciplineRating: 2, followedRules: false, chartUrl: nil,
            createdAt: "2026-12-02T10:00:00Z", updatedAt: "2026-12-02T11:00:00Z"
        )

        let trades = [followedTrade, brokenTrade]
        let summary = PsychologySummary.compute(from: trades, summaryStats: nil)

        #expect(summary.disciplineRate == 50.0)
        #expect(summary.followedPnl == 100.0)
        #expect(summary.brokenPnl == -50.0)
        #expect(summary.brokenTradesCount == 1)
        #expect(summary.averageRating == 3.5)

        #expect(PsychologySummary.tradesWithNotes(from: trades, filter: .all).count == 2)
        #expect(PsychologySummary.tradesWithNotes(from: trades, filter: .followed).count == 1)
        #expect(PsychologySummary.tradesWithNotes(from: trades, filter: .broken).count == 1)
    }

    @Test func errorIsCancellationDetectsCancellationErrors() {
        #expect(CancellationError().isCancellationError == true)
        #expect(URLError(.cancelled).isCancellationError == true)
        #expect(NSError(domain: NSURLErrorDomain, code: NSURLErrorCancelled).isCancellationError == true)
        #expect(APIError.networkError(L10n.tr(.errorNetwork)).isCancellationError == false)
        #expect(URLError(.notConnectedToInternet).isCancellationError == false)
    }

    @MainActor
    @Test func analyticsStoreIgnoresCancellationErrorsAndSurfacesNetworkErrors() async {
        let mock = FailingAnalyticsService()
        let store = AnalyticsStore(analyticsService: mock)

        mock.errorToThrow = CancellationError()
        await store.loadAnalytics(accountId: nil)
        #expect(store.errorMessage == nil)
        #expect(store.isLoading == false)

        mock.errorToThrow = URLError(.cancelled)
        await store.loadAnalytics(accountId: nil)
        #expect(store.errorMessage == nil)
        #expect(store.isLoading == false)

        mock.errorToThrow = APIError.networkError(L10n.tr(.errorNetwork))
        await store.loadAnalytics(accountId: nil)
        #expect(store.errorMessage == L10n.tr(.errorNetwork))
        #expect(store.isLoading == false)
    }

    @Test func decodesBackendErrorPayloadAndParams() throws {
        let json = """
        {
          "detail": "Fallback error text",
          "code": "RATE_LIMIT_EXCEEDED",
          "params": {
            "retry_after": 30,
            "ratio": 1.5,
            "endpoint": "/auth/login",
            "locked": true,
            "optional": null
          }
        }
        """.data(using: .utf8)!

        let payload = try JSONDecoder().decode(BackendErrorPayload.self, from: json)
        #expect(payload.detail == "Fallback error text")
        #expect(payload.code == "RATE_LIMIT_EXCEEDED")
        #expect(payload.params["retry_after"] == .int(30))
        #expect(payload.params["ratio"] == .double(1.5))
        #expect(payload.params["endpoint"] == .string("/auth/login"))
        #expect(payload.params["locked"] == .bool(true))
        #expect(payload.params["optional"] == .null)
        #expect(payload.fallbackMessage == "Fallback error text")
    }

    @Test func apiErrorLocalizesKnownCodeAndFallsBackForUnknownCode() {
        let previous = L10n.currentLanguage
        defer { L10n.setCurrentLanguage(previous) }

        let knownError = APIError.unauthorized(
            code: "INVALID_CREDENTIALS",
            params: [:],
            message: "Server fallback text"
        )
        #expect(knownError.errorCode == "INVALID_CREDENTIALS")

        L10n.setCurrentLanguage(.uk)
        #expect(knownError.errorDescription == "Невірний логін або пароль")

        L10n.setCurrentLanguage(.en)
        #expect(knownError.errorDescription == "Invalid username or password")

        let unknownError = APIError.serverError(
            statusCode: 400,
            code: "SOME_UNMAPPED_BACKEND_CODE",
            params: ["field": .string("symbol")],
            message: "Server fallback text"
        )
        #expect(unknownError.errorDescription == "Server fallback text")

        let interpolated = L10n.interpolate(
            "Мінімальна довжина {min_length} символів для {field}",
            params: ["min_length": .int(8), "field": .string("password")]
        )
        #expect(interpolated == "Мінімальна довжина 8 символів для password")
    }

    @Test func apiClientParsesStructuredErrorCodeAndLocalizes() async {
        let previous = L10n.currentLanguage
        defer { L10n.setCurrentLanguage(previous) }
        L10n.setCurrentLanguage(.uk)

        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [MockErrorURLProtocol.self]
        let session = URLSession(configuration: configuration)
        let client = APIClient(session: session, tokenStorage: InMemoryTokenStorage())

        MockErrorURLProtocol.nextResponse = (
            statusCode: 401,
            data: """
            {
              "detail": "Invalid credentials",
              "code": "INVALID_CREDENTIALS",
              "params": {}
            }
            """.data(using: .utf8)!
        )

        do {
            let _: EmptyDecodableForTest = try await client.get("/auth/me")
            Issue.record("Expected APIError.unauthorized to be thrown")
        } catch let error as APIError {
            #expect(error.errorCode == "INVALID_CREDENTIALS")
            #expect(error.errorDescription == "Невірний логін або пароль")
        } catch {
            Issue.record("Unexpected error type: \(error)")
        }

        MockErrorURLProtocol.nextResponse = (
            statusCode: 422,
            data: """
            {
              "detail": "Backward compatible detail",
              "code": "UNKNOWN_VALIDATION_CODE",
              "params": { "min_length": 6 }
            }
            """.data(using: .utf8)!
        )

        do {
            let _: EmptyDecodableForTest = try await client.get("/trades")
            Issue.record("Expected APIError.serverError to be thrown")
        } catch let error as APIError {
            #expect(error.errorCode == "UNKNOWN_VALIDATION_CODE")
            #expect(error.errorDescription == "Backward compatible detail")
        } catch {
            Issue.record("Unexpected error type: \(error)")
        }
    }

    @Test func allBackendErrorCodesResolveInEnglishAndUkrainian() {
        let previous = L10n.currentLanguage
        defer { L10n.setCurrentLanguage(previous) }

        for errorCode in BackendErrorCode.allCases {
            for language in [AppLanguage.en, AppLanguage.uk] {
                let resolved = L10n.localizedError(
                    code: errorCode.rawValue,
                    params: [:],
                    fallback: "__FALLBACK__",
                    language: language
                )
                #expect(resolved != "__FALLBACK__", "Missing localization for \(errorCode.rawValue) in \(language.resolvedCode)")
                #expect(!resolved.isEmpty, "Empty localization for \(errorCode.rawValue) in \(language.resolvedCode)")
            }
        }
    }

    @Test func backendErrorCodesInterpolateParamsAndConditionalSuffixes() {
        let previous = L10n.currentLanguage
        defer { L10n.setCurrentLanguage(previous) }

        let rateLimitedUk = L10n.localizedError(
            code: BackendErrorCode.otpRateLimited.rawValue,
            params: ["seconds": .int(45)],
            fallback: "fallback",
            language: .uk
        )
        #expect(rateLimitedUk == "Зачекайте ще 45 секунд перед повторним запитом коду.")

        let rateLimitedEn = L10n.localizedError(
            code: BackendErrorCode.otpRateLimited.rawValue,
            params: ["seconds": .int(45)],
            fallback: "fallback",
            language: .en
        )
        #expect(rateLimitedEn == "Please wait 45 seconds before requesting a new code.")

        let otpInvalidWithAttempts = L10n.localizedError(
            code: BackendErrorCode.otpInvalid.rawValue,
            params: ["remaining_attempts": .int(2)],
            fallback: "fallback",
            language: .uk
        )
        #expect(otpInvalidWithAttempts == "Невірний код підтвердження. Залишилось спроб: 2.")

        let otpInvalidNoAttempts = L10n.localizedError(
            code: BackendErrorCode.otpInvalid.rawValue,
            params: [:],
            fallback: "fallback",
            language: .en
        )
        #expect(otpInvalidNoAttempts == "Invalid verification code.")

        let otpSendFailedWithErr = L10n.localizedError(
            code: BackendErrorCode.otpSendFailed.rawValue,
            params: ["error": .string("SMTP timeout")],
            fallback: "fallback",
            language: .uk
        )
        #expect(otpSendFailedWithErr == "Не вдалося надіслати код на пошту: SMTP timeout")

        let otpSendFailedNoErr = L10n.localizedError(
            code: BackendErrorCode.otpSendFailed.rawValue,
            params: [:],
            fallback: "fallback",
            language: .uk
        )
        #expect(otpSendFailedNoErr == "Не вдалося надіслати код на пошту")

        let missingCols = L10n.localizedError(
            code: BackendErrorCode.importCsvMissingColumns.rawValue,
            params: ["columns": .string("time, coin")],
            fallback: "fallback",
            language: .en
        )
        #expect(missingCols == "Invalid Hyperliquid file format. Missing columns: time, coin")
    }

    @Test func decodesPydanticValidationArrayDetailFallback() throws {
        let json = """
        {
          "detail": [
            {
              "loc": ["body", "email"],
              "msg": "value is not a valid email address",
              "type": "value_error"
            }
          ]
        }
        """.data(using: .utf8)!

        let payload = try JSONDecoder().decode(BackendErrorPayload.self, from: json)
        #expect(payload.code == nil)
        #expect(payload.fallbackMessage == "value is not a valid email address")
    }

    @Test func tradeRequestsOmitManualPnlField() throws {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase

        let createRequest = TradeCreateRequest(
            accountId: 1,
            symbol: "BTC/USDT",
            market: MarketType.crypto.rawValue,
            direction: DirectionType.long.rawValue,
            status: TradeStatus.closed.rawValue,
            entryDate: "2026-12-22T10:00:00Z",
            exitDate: "2026-12-22T12:00:00Z",
            entryPrice: 95000,
            exitPrice: 96000,
            quantity: 0.1,
            stopLoss: nil,
            takeProfit: nil,
            fees: 2.5,
            funding: -0.75,
            tags: "",
            setupNotes: nil,
            postTradeNotes: nil,
            disciplineRating: 5,
            followedRules: true,
            chartUrl: nil
        )
        let createObject = try JSONSerialization.jsonObject(with: encoder.encode(createRequest)) as? [String: Any]
        #expect(createObject?["pnl"] == nil)
        #expect(createObject?["entry_price"] as? Double == 95000)
        #expect(createObject?["exit_price"] as? Double == 96000)
        #expect(createObject?["fees"] as? Double == 2.5)
        #expect(createObject?["funding"] as? Double == -0.75)

        let updateRequest = TradeUpdateRequest(
            accountId: 1,
            symbol: "BTC/USDT",
            market: MarketType.crypto.rawValue,
            direction: DirectionType.long.rawValue,
            status: TradeStatus.closed.rawValue,
            entryDate: "2026-12-22T10:00:00Z",
            exitDate: "2026-12-22T12:00:00Z",
            entryPrice: 95000,
            exitPrice: 96000,
            quantity: 0.1,
            stopLoss: nil,
            takeProfit: nil,
            fees: 2.5,
            funding: -0.75,
            tags: "",
            setupNotes: nil,
            postTradeNotes: nil,
            disciplineRating: 5,
            followedRules: true,
            chartUrl: nil
        )
        let updateObject = try JSONSerialization.jsonObject(with: encoder.encode(updateRequest)) as? [String: Any]
        #expect(updateObject?["pnl"] == nil)
        #expect(updateObject?["entry_price"] as? Double == 95000)
        #expect(updateObject?["exit_price"] as? Double == 96000)
        #expect(updateObject?["fees"] as? Double == 2.5)
        #expect(updateObject?["funding"] as? Double == -0.75)
    }
}

@MainActor
private final class MockDepositService: DepositServiceProtocol {
    func getDeposits(accountId: Int?, skip: Int, limit: Int) async throws -> DepositListResponse {
        DepositListResponse(
            items: [
                Deposit(
                    id: 1, userId: 1, accountId: 10, amount: 500,
                    depositDate: "2026-12-01T10:00:00Z", note: "Top up",
                    createdAt: "2026-12-01T10:00:00Z", type: "deposit"
                ),
                Deposit(
                    id: 2, userId: 1, accountId: 10, amount: -100,
                    depositDate: "2026-12-02T10:00:00Z", note: "Cash out",
                    createdAt: "2026-12-02T10:00:00Z", type: "withdraw"
                ),
            ],
            totalAmount: 400,
            count: 2,
            totalDeposited: 500,
            totalWithdrawn: 100
        )
    }

    func createOperation(_ request: DepositCreateRequest) async throws -> Deposit {
        Deposit(
            id: 3, userId: 1, accountId: request.accountId, amount: request.amount,
            depositDate: request.depositDate, note: request.note,
            createdAt: request.depositDate, type: request.type
        )
    }

    func deleteDeposit(id: Int) async throws {}
}

@MainActor
private final class MockAnalyticsService: AnalyticsServiceProtocol {
    func getAnalytics(month: String?, accountId: Int?) async throws -> AnalyticsResponse {
        AnalyticsResponse(
            overallTotalPnl: 300,
            overallTradePnl: 300,
            overallFundingPnl: 0,
            overallTotalTrades: 5,
            totalDeposits: 1000,
            currentBalance: 1300,
            overallDepositGrowthPct: 30,
            selectedMonth: month ?? "2026-12",
            availableMonths: [
                MonthlySummaryItem(
                    month: "2026-12",
                    label: "Грудень 2026",
                    tradesCount: 5,
                    winningTrades: 4,
                    losingTrades: 1,
                    winRate: 80,
                    totalPnl: 300,
                    profitFactor: 3.5,
                    depositsAmount: 0,
                    cumulativeDeposits: 1000,
                    depositGrowthPct: 30
                )
            ],
            summary: SummaryStats(
                totalTrades: 5, winningTrades: 4, losingTrades: 1, breakevenTrades: 0, openTrades: 0,
                winRate: 80, totalPnl: 300, grossProfit: 350, grossLoss: -50, profitFactor: 7,
                averageTrade: 60, averageWin: 87.5, averageLoss: -50, bestTrade: 150, worstTrade: -50,
                maxConsecutiveWins: 3, maxConsecutiveLosses: 1, ruleDisciplineRate: 100,
                periodDeposits: 0, periodCumulativeDeposits: 1000, periodDepositGrowthPct: 30
            ),
            equityCurve: [],
            balanceCurve: [],
            byMarket: [],
            byDirection: [],
            byTag: [],
            bySymbol: [],
            byDayOfWeek: [],
            dailyActivity: []
        )
    }
}

@MainActor
private final class MockTradeService: TradeServiceProtocol {
    func getTrades(
        accountId: Int?,
        filters: TradeFilters,
        skip: Int,
        limit: Int
    ) async throws -> TradeListResponse {
        TradeListResponse(
            items: [
                Trade(
                    id: 101, userId: 1, accountId: 10, symbol: "BTC/USDT",
                    market: "CRYPTO", direction: "LONG", status: "CLOSED",
                    entryDate: "2026-12-01T10:00:00Z", exitDate: "2026-12-01T14:30:00Z",
                    entryPrice: 95000, exitPrice: 96500, quantity: 0.1,
                    stopLoss: 94000, takeProfit: 97000, fees: 5, funding: 0,
                    pnl: 145, pnlPercentage: 1.53, rMultiple: 1.45,
                    tags: "breakout", setupNotes: nil, postTradeNotes: nil,
                    disciplineRating: 5, followedRules: true, chartUrl: nil,
                    createdAt: "2026-12-01T10:00:00Z", updatedAt: "2026-12-01T14:30:00Z"
                )
            ],
            total: 1
        )
    }

    func getTrade(id: Int) async throws -> Trade { fatalError("Unused") }
    func createTrade(_ request: TradeCreateRequest) async throws -> Trade { fatalError("Unused") }
    func updateTrade(id: Int, request: TradeUpdateRequest) async throws -> Trade { fatalError("Unused") }
    func deleteTrade(id: Int) async throws {}
}

@MainActor
private final class PaginatedMockTradeService: TradeServiceProtocol {
    let totalTrades: Int
    private(set) var requestedMonths: [String?] = []
    private(set) var requestedSkips: [Int] = []

    init(totalTrades: Int) {
        self.totalTrades = totalTrades
    }

    func getTrades(
        accountId: Int?,
        filters: TradeFilters,
        skip: Int,
        limit: Int
    ) async throws -> TradeListResponse {
        requestedMonths.append(filters.month)
        requestedSkips.append(skip)

        let end = min(skip + limit, totalTrades)
        let items: [Trade] = (skip..<end).map { idx in
            Trade(
                id: idx + 1, userId: 1, accountId: accountId, symbol: "BTC/USDT",
                market: "CRYPTO", direction: "LONG", status: "CLOSED",
                entryDate: "2026-12-03T10:00:00Z", exitDate: "2026-12-03T11:00:00Z",
                entryPrice: 95000, exitPrice: 95100, quantity: 0.1,
                stopLoss: nil, takeProfit: nil, fees: 0, funding: 0,
                pnl: 10, pnlPercentage: 0.1, rMultiple: 1.0,
                tags: nil, setupNotes: nil, postTradeNotes: nil,
                disciplineRating: 5, followedRules: true, chartUrl: nil,
                createdAt: "2026-12-03T10:00:00Z", updatedAt: "2026-12-03T11:00:00Z"
            )
        }
        return TradeListResponse(items: items, total: totalTrades)
    }

    func getTrade(id: Int) async throws -> Trade { fatalError("Unused") }
    func createTrade(_ request: TradeCreateRequest) async throws -> Trade { fatalError("Unused") }
    func updateTrade(id: Int, request: TradeUpdateRequest) async throws -> Trade { fatalError("Unused") }
    func deleteTrade(id: Int) async throws {}
}

@MainActor
private final class MockAccountService: AccountServiceProtocol {
    func getAccounts(skip: Int, limit: Int) async throws -> AccountListResponse {
        AccountListResponse(
            items: [
                TradingAccount(
                    id: 1, userId: 1, name: "HL Main", platform: "HYPERLIQUID",
                    accountType: "FUTURES", currency: "USD", color: "#c49bff",
                    isDefault: true, createdAt: "2026-01-01T00:00:00Z",
                    tradesCount: 10, openTrades: 2, totalPnl: 250.0,
                    tradePnl: 250.0, fundingPnl: 0, totalDeposits: 1250.0, currentBalance: 1500.0
                ),
                TradingAccount(
                    id: 2, userId: 1, name: "OKX Spot", platform: "OKX",
                    accountType: "SPOT", currency: "USD", color: "#60a5fa",
                    isDefault: false, createdAt: "2026-01-02T00:00:00Z",
                    tradesCount: 5, openTrades: 1, totalPnl: 50.0,
                    tradePnl: 50.0, fundingPnl: 0, totalDeposits: 950.0, currentBalance: 1000.0
                ),
            ],
            total: 2
        )
    }

    func createAccount(_ request: AccountCreateRequest) async throws -> TradingAccount {
        TradingAccount(
            id: 3, userId: 1, name: request.name, platform: request.platform,
            accountType: request.accountType, currency: request.currency, color: request.color,
            isDefault: request.isDefault, createdAt: "2026-01-03T00:00:00Z",
            tradesCount: 0, openTrades: 0, totalPnl: 0,
            tradePnl: 0, fundingPnl: 0, totalDeposits: 0, currentBalance: 0
        )
    }

    func updateAccount(id: Int, request: AccountUpdateRequest) async throws -> TradingAccount {
        fatalError("Unused")
    }

    func deleteAccount(id: Int, deleteData: Bool) async throws {}

    func clearAccountTrades(accountId: Int) async throws -> DeleteTradesResponse {
        DeleteTradesResponse(deletedCount: 0)
    }
}

@MainActor
private final class MockAuthService: AuthServiceProtocol {
    private var token: String?

    func getToken() async -> String? {
        token
    }

    func setToken(_ token: String?) async {
        self.token = token
    }

    func getMe() async throws -> User {
        User(id: 1, email: "alex@gmail.com", username: "alex", createdAt: "2026-01-01T00:00:00Z")
    }

    func login(usernameOrEmail: String, password: String) async throws -> LoginResult {
        if usernameOrEmail == "trader" {
            let user = User(id: 1, email: "demo@tradebook.app", username: "trader", createdAt: "2026-01-01T00:00:00Z")
            let auth = AuthResponse(accessToken: "demo-token", tokenType: "bearer", user: user)
            token = auth.accessToken
            return .authenticated(auth)
        }
        return .otpRequired(
            LoginOtpRequiredResponse(
                otpRequired: true,
                tempToken: "temp-123",
                emailMasked: "a***@gmail.com",
                message: "Код надіслано"
            )
        )
    }

    func verifyLoginOtp(tempToken: String, otpCode: String) async throws -> AuthResponse {
        let user = User(id: 2, email: "alex@gmail.com", username: "alex", createdAt: "2026-01-01T00:00:00Z")
        let auth = AuthResponse(accessToken: "verified-token", tokenType: "bearer", user: user)
        token = auth.accessToken
        return auth
    }

    func sendRegisterOtp(email: String, username: String, password: String) async throws -> OtpSendResponse {
        OtpSendResponse(message: "Sent", email: email, expiresInSeconds: 600, cooldownSeconds: 60)
    }

    func register(email: String, username: String, password: String, otpCode: String) async throws -> AuthResponse {
        let user = User(id: 3, email: email, username: username, createdAt: "2026-01-01T00:00:00Z")
        let auth = AuthResponse(accessToken: "reg-token", tokenType: "bearer", user: user)
        token = auth.accessToken
        return auth
    }

    func resendOtp(email: String?, tempToken: String?, purpose: OtpPurpose) async throws -> OtpSendResponse {
        OtpSendResponse(message: "Resent", email: email ?? "a***@gmail.com", expiresInSeconds: 600, cooldownSeconds: 60)
    }
}

private final class FailingAnalyticsService: AnalyticsServiceProtocol, @unchecked Sendable {
    var errorToThrow: Error = CancellationError()

    func getAnalytics(month: String?, accountId: Int?) async throws -> AnalyticsResponse {
        throw errorToThrow
    }
}

private struct EmptyDecodableForTest: Decodable {}

private final class InMemoryTokenStorage: TokenStorage, @unchecked Sendable {
    private var token: String?
    func saveToken(_ token: String) { self.token = token }
    func loadToken() -> String? { token }
    func deleteToken() { token = nil }
}

private final class MockErrorURLProtocol: URLProtocol, @unchecked Sendable {
    nonisolated(unsafe) static var nextResponse: (statusCode: Int, data: Data) = (200, Data())

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        let response = HTTPURLResponse(
            url: request.url ?? URL(string: "https://example.com")!,
            statusCode: Self.nextResponse.statusCode,
            httpVersion: nil,
            headerFields: ["Content-Type": "application/json"]
        )!
        client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Self.nextResponse.data)
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
