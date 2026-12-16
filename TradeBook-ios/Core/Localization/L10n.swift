import Foundation
import os

protocol L10nFormatArg: Sendable {
    var cVarArg: CVarArg { get }
}

extension String: L10nFormatArg {
    var cVarArg: CVarArg { self as NSString }
}

extension Int: L10nFormatArg {
    var cVarArg: CVarArg { self }
}

extension Double: L10nFormatArg {
    var cVarArg: CVarArg { self }
}

enum L10n {
    enum Key: String, CaseIterable, Sendable {
        // MARK: - App & Common
        case appName = "app.name"
        case commonDone = "common.done"
        case commonCancel = "common.cancel"
        case commonSave = "common.save"
        case commonSaveChanges = "common.save_changes"
        case commonEdit = "common.edit"
        case commonDelete = "common.delete"
        case commonAdd = "common.add"
        case commonClose = "common.close"
        case commonReset = "common.reset"
        case commonClear = "common.clear"
        case commonOptional = "common.optional"
        case commonAll = "common.all"
        case commonToday = "common.today"

        // MARK: - Language
        case languageSystem = "language.system"
        case languageUkrainian = "language.uk"
        case languageEnglish = "language.en"

        // MARK: - Theme
        case themeTitle = "theme.title"
        case themeLight = "theme.light"
        case themeDark = "theme.dark"
        case themeSystem = "theme.system"
        case themeLightSubtitle = "theme.light.subtitle"
        case themeDarkSubtitle = "theme.dark.subtitle"
        case themeSystemSubtitle = "theme.system.subtitle"

        // MARK: - Tabs
        case tabInsights = "tab.insights"
        case tabOverview = "tab.overview"
        case tabTrades = "tab.trades"
        case tabCalendar = "tab.calendar"
        case tabProfile = "tab.profile"

        // MARK: - Errors
        case errorInvalidUrl = "error.invalid_url"
        case errorInvalidResponse = "error.invalid_response"
        case errorDecoding = "error.decoding"
        case errorNetwork = "error.network"
        case errorSessionExpired = "error.session_expired"
        case errorInvalidCredentials = "error.invalid_credentials"
        case errorRequestStatus = "error.request_status"

        // MARK: - Home
        case homeWelcome = "home.welcome"
        case homePlaceholderSubtitle = "home.placeholder_subtitle"

        // MARK: - Auth
        case authTagline = "auth.tagline"
        case authFooterSecurity = "auth.footer_security"
        case authTabLogin = "auth.tab.login"
        case authTabRegister = "auth.tab.register"
        case authFieldOtpEmail = "auth.field.otp_email"
        case authFieldUsername = "auth.field.username"
        case authFieldLoginOrEmail = "auth.field.login_or_email"
        case authFieldLoginPlaceholder = "auth.field.login_placeholder"
        case authFieldPassword = "auth.field.password"
        case authFieldShowPassword = "auth.field.show_password"
        case authFieldHidePassword = "auth.field.hide_password"
        case authButtonWait = "auth.button.wait"
        case authButtonSendCode = "auth.button.send_code"
        case authButtonSignIn = "auth.button.sign_in"
        case authErrorFillAllFields = "auth.error.fill_all_fields"
        case authErrorPasswordMinLength = "auth.error.password_min_length"
        case authErrorEnterLoginAndPassword = "auth.error.enter_login_and_password"
        case authErrorEnterFullOtp = "auth.error.enter_full_otp"
        case authErrorOtpSessionExpired = "auth.error.otp_session_expired"
        case authInfoOtpResent = "auth.info.otp_resent"
        case authOtpBackRegister = "auth.otp.back_register"
        case authOtpBackLogin = "auth.otp.back_login"
        case authOtpTitleRegister = "auth.otp.title_register"
        case authOtpTitleLogin = "auth.otp.title_login"
        case authOtpSubtitle = "auth.otp.subtitle"
        case authOtpResendIn = "auth.otp.resend_in"
        case authOtpSecondsShort = "auth.otp.seconds_short"
        case authOtpSending = "auth.otp.sending"
        case authOtpResend = "auth.otp.resend"
        case authOtpVerifying = "auth.otp.verifying"
        case authOtpCompleteRegistration = "auth.otp.complete_registration"
        case authOtpVerifyAndSignIn = "auth.otp.verify_and_sign_in"
        case authOtpFooterProtection = "auth.otp.footer_protection"

        // MARK: - Profile & Donations
        case profileTitle = "profile.title"
        case profileSectionCapital = "profile.section.capital"
        case profileAccountsTitle = "profile.accounts.title"
        case profileAccountsAllCount = "profile.accounts.all_count"
        case profileDepositsTitle = "profile.deposits.title"
        case profileDepositsSubtitle = "profile.deposits.subtitle"
        case profilePsychologyTitle = "profile.psychology.title"
        case profilePsychologySubtitle = "profile.psychology.subtitle"
        case profileSectionSettings = "profile.section.settings"
        case profileThemeTitle = "profile.theme.title"
        case profileLanguageTitle = "profile.language.title"
        case profileSectionSupport = "profile.section.support"
        case profileSupportTitle = "profile.support.title"
        case profileSupportSubtitle = "profile.support.subtitle"
        case profileLogout = "profile.logout"
        case donationNavTitle = "donation.nav_title"
        case donationTitle = "donation.title"
        case donationSubtitle = "donation.subtitle"
        case donationNetworks = "donation.networks"
        case donationWalletAddress = "donation.wallet_address"
        case donationCopied = "donation.copied"
        case donationCopy = "donation.copy"

        // MARK: - Accounts
        case accountsTitle = "accounts.title"
        case accountsAll = "accounts.all"
        case accountsSelectedA11y = "accounts.selected_a11y"
        case accountsTotalStats = "accounts.total_stats"
        case accountsSectionList = "accounts.section.list"
        case accountsAdd = "accounts.add"
        case accountsDefaultBadge = "accounts.default_badge"
        case accountsRowMeta = "accounts.row_meta"
        case accountsClearTrades = "accounts.clear_trades"
        case accountsClearDialogTitle = "accounts.clear_dialog.title"
        case accountsClearDialogConfirm = "accounts.clear_dialog.confirm"
        case accountsClearDialogMessage = "accounts.clear_dialog.message"
        case accountsDeleteDialogTitle = "accounts.delete_dialog.title"
        case accountsDeleteDialogWithData = "accounts.delete_dialog.with_data"
        case accountsDeleteDialogAccountOnly = "accounts.delete_dialog.account_only"
        case accountsDeleteDialogMessage = "accounts.delete_dialog.message"
        case accountsInfoClearedTrades = "accounts.info.cleared_trades"
        case accountsInfoDeleted = "accounts.info.deleted"
        case accountsFormNewTitle = "accounts.form.new_title"
        case accountsFormEditTitle = "accounts.form.edit_title"
        case accountsFormSectionGeneral = "accounts.form.section.general"
        case accountsFormName = "accounts.form.name"
        case accountsFormNamePlaceholder = "accounts.form.name_placeholder"
        case accountsFormPlatform = "accounts.form.platform"
        case accountsFormType = "accounts.form.type"
        case accountsFormSectionAppearance = "accounts.form.section.appearance"
        case accountsFormColor = "accounts.form.color"
        case accountsFormColorA11y = "accounts.form.color_a11y"
        case accountsFormDefaultToggle = "accounts.form.default_toggle"
        case accountsFormDefaultSubtitle = "accounts.form.default_subtitle"
        case accountsFormCreateButton = "accounts.form.create_button"
        case accountsFormErrorEmptyName = "accounts.form.error.empty_name"
        case accountsTypePersonal = "accounts.type.personal"
        case accountsTypeFutures = "accounts.type.futures"
        case accountsTypeSpot = "accounts.type.spot"
        case accountsTypeProp = "accounts.type.prop"

        // MARK: - Deposits
        case depositsTitle = "deposits.title"
        case depositsTypeDeposit = "deposits.type.deposit"
        case depositsTypeWithdraw = "deposits.type.withdraw"
        case depositsFilterAll = "deposits.filter.all"
        case depositsFilterDeposits = "deposits.filter.deposits"
        case depositsFilterWithdrawals = "deposits.filter.withdrawals"
        case depositsSummaryNet = "deposits.summary.net"
        case depositsSummaryDeposited = "deposits.summary.deposited"
        case depositsSummaryWithdrawn = "deposits.summary.withdrawn"
        case depositsFormSection = "deposits.form.section"
        case depositsFormAccount = "deposits.form.account"
        case depositsFormSelectAccount = "deposits.form.select_account"
        case depositsFormAmount = "deposits.form.amount"
        case depositsFormDate = "deposits.form.date"
        case depositsFormNote = "deposits.form.note"
        case depositsFormNotePlaceholderDeposit = "deposits.form.note_placeholder_deposit"
        case depositsFormNotePlaceholderWithdraw = "deposits.form.note_placeholder_withdraw"
        case depositsFormSubmitDeposit = "deposits.form.submit_deposit"
        case depositsFormSubmitWithdraw = "deposits.form.submit_withdraw"
        case depositsFormErrorInvalidAmount = "deposits.form.error.invalid_amount"
        case depositsHistorySection = "deposits.history.section"
        case depositsHistoryEmpty = "deposits.history.empty"
        case depositsHistoryDefaultDeposit = "deposits.history.default_deposit"
        case depositsHistoryDefaultWithdraw = "deposits.history.default_withdraw"
        case depositsHistoryDeleteA11y = "deposits.history.delete_a11y"

        // MARK: - Calendar
        case calendarTitle = "calendar.title"
        case calendarPrevMonth = "calendar.prev_month"
        case calendarNextMonth = "calendar.next_month"
        case calendarMonthlyPnl = "calendar.monthly_pnl"
        case calendarDaysWl = "calendar.days_wl"
        case calendarTradesLabel = "calendar.trades_label"
        case calendarCellTradesShort = "calendar.cell_trades_short"
        case calendarDayStats = "calendar.day_stats"
        case calendarNoTradesForDay = "calendar.no_trades_for_day"
        case calendarTapDayHint = "calendar.tap_day_hint"
        case calendarWeekdayMon = "calendar.weekday.mon"
        case calendarWeekdayTue = "calendar.weekday.tue"
        case calendarWeekdayWed = "calendar.weekday.wed"
        case calendarWeekdayThu = "calendar.weekday.thu"
        case calendarWeekdayFri = "calendar.weekday.fri"
        case calendarWeekdaySat = "calendar.weekday.sat"
        case calendarWeekdaySun = "calendar.weekday.sun"
        case calendarWeekdayMonday = "calendar.weekday.monday"
        case calendarWeekdayTuesday = "calendar.weekday.tuesday"
        case calendarWeekdayWednesday = "calendar.weekday.wednesday"
        case calendarWeekdayThursday = "calendar.weekday.thursday"
        case calendarWeekdayFriday = "calendar.weekday.friday"
        case calendarWeekdaySaturday = "calendar.weekday.saturday"
        case calendarWeekdaySunday = "calendar.weekday.sunday"
        case calendarMonth1 = "calendar.month.1"
        case calendarMonth2 = "calendar.month.2"
        case calendarMonth3 = "calendar.month.3"
        case calendarMonth4 = "calendar.month.4"
        case calendarMonth5 = "calendar.month.5"
        case calendarMonth6 = "calendar.month.6"
        case calendarMonth7 = "calendar.month.7"
        case calendarMonth8 = "calendar.month.8"
        case calendarMonth9 = "calendar.month.9"
        case calendarMonth10 = "calendar.month.10"
        case calendarMonth11 = "calendar.month.11"
        case calendarMonth12 = "calendar.month.12"

        // MARK: - Analytics, Overview & Charts
        case analyticsAllMonths = "analytics.all_months"
        case insightsTitle = "insights.title"
        case insightsLoading = "insights.loading"
        case insightsNetPnlPeriod = "insights.net_pnl_period"
        case insightsBalance = "insights.balance"
        case insightsWinRate = "insights.win_rate"
        case insightsProfitFactor = "insights.profit_factor"
        case insightsKeyMetrics = "insights.key_metrics"
        case insightsTotalTrades = "insights.total_trades"
        case insightsWinLossShort = "insights.win_loss_short"
        case insightsDiscipline = "insights.discipline"
        case insightsRuleAdherence = "insights.rule_adherence"
        case insightsAvgProfit = "insights.avg_profit"
        case insightsBestTrade = "insights.best_trade"
        case insightsAvgLoss = "insights.avg_loss"
        case insightsWorstTrade = "insights.worst_trade"
        case insightsWinStreak = "insights.win_streak"
        case insightsLossStreak = "insights.loss_streak"
        case insightsMaxStreak = "insights.max_streak"
        case insightsByDirection = "insights.by_direction"
        case insightsPnlByWeekday = "insights.pnl_by_weekday"
        case insightsTopSymbols = "insights.top_symbols"
        case insightsByTags = "insights.by_tags"
        case insightsItemMeta = "insights.item_meta"
        case overviewTitle = "overview.title"
        case overviewLoading = "overview.loading"
        case overviewToolbarDeposits = "overview.toolbar.deposits"
        case overviewToolbarNewTrade = "overview.toolbar.new_trade"
        case overviewTotalBalanceAll = "overview.total_balance_all"
        case overviewTotalPnl = "overview.total_pnl"
        case overviewDeposits = "overview.deposits"
        case overviewOpenTrades = "overview.open_trades"
        case overviewMonthlyStats = "overview.monthly_stats"
        case overviewRecentTrades = "overview.recent_trades"
        case overviewAllTrades = "overview.all_trades"
        case overviewNoTrades = "overview.no_trades"
        case chartDynamics = "chart.dynamics"
        case chartModeEquity = "chart.mode.equity"
        case chartModeBalance = "chart.mode.balance"
        case chartCurrentPnlHint = "chart.current_pnl_hint"
        case chartTradePnl = "chart.trade_pnl"
        case chartCurrentBalanceHint = "chart.current_balance_hint"
        case chartEmptyEquity = "chart.empty_equity"
        case chartEmptyBalance = "chart.empty_balance"
        case chartAxisZero = "chart.axis.zero"
        case chartAxisTrade = "chart.axis.trade"
        case chartAxisPnl = "chart.axis.pnl"
        case chartAxisSelected = "chart.axis.selected"
        case chartAxisStep = "chart.axis.step"
        case chartAxisBalance = "chart.axis.balance"
        case chartAxisDay = "chart.axis.day"

        // MARK: - Psychology
        case psychologyTitle = "psychology.title"
        case psychologyFilterAll = "psychology.filter.all"
        case psychologyFilterFollowed = "psychology.filter.followed"
        case psychologyFilterBroken = "psychology.filter.broken"
        case psychologyNotesHeader = "psychology.notes_header"
        case psychologyRuleAdherence = "psychology.rule_adherence"
        case psychologySelfRating = "psychology.self_rating"
        case psychologyFollowedPnl = "psychology.followed_pnl"
        case psychologyBrokenPnl = "psychology.broken_pnl"
        case psychologyViolationsCount = "psychology.violations_count"
        case psychologySetupLabel = "psychology.setup_label"
        case psychologyConclusionLabel = "psychology.conclusion_label"
        case psychologyEmptyTitle = "psychology.empty_title"
        case psychologyEmptySubtitle = "psychology.empty_subtitle"

        // MARK: - Trades
        case tradeMarketCrypto = "trade.market.crypto"
        case tradeMarketForex = "trade.market.forex"
        case tradeMarketStocks = "trade.market.stocks"
        case tradeMarketFutures = "trade.market.futures"
        case tradeMarketCommodities = "trade.market.commodities"
        case tradeMarketOther = "trade.market.other"
        case tradeDirectionLong = "trade.direction.long"
        case tradeDirectionShort = "trade.direction.short"
        case tradeStatusOpen = "trade.status.open"
        case tradeStatusClosed = "trade.status.closed"
        case tradeStatusCancelled = "trade.status.cancelled"
        case tradeStatusPlanned = "trade.status.planned"
        case tradeSortDateDesc = "trade.sort.date_desc"
        case tradeSortDateAsc = "trade.sort.date_asc"
        case tradeSortPnlDesc = "trade.sort.pnl_desc"
        case tradeSortPnlAsc = "trade.sort.pnl_asc"
        case tradesJournalTitle = "trades.journal_title"
        case tradesSearchPlaceholder = "trades.search_placeholder"
        case tradesLoading = "trades.loading"
        case tradesEmptyTitle = "trades.empty_title"
        case tradesEmptySubtitleNoFilters = "trades.empty_subtitle_no_filters"
        case tradesEmptySubtitleFiltered = "trades.empty_subtitle_filtered"
        case tradesAddButton = "trades.add_button"
        case tradesFilterAllStatuses = "trades.filter.all_statuses"
        case tradesFilterAllDirections = "trades.filter.all_directions"
        case tradesFilterAllMarkets = "trades.filter.all_markets"
        case tradesRowInProgress = "trades.row.in_progress"
        case tradesRowLimitOrder = "trades.row.limit_order"
        case tradeDetailTitle = "trade.detail.title"
        case tradeDetailPositionDirection = "trade.detail.position_direction"
        case tradeDetailNetPnlResult = "trade.detail.net_pnl_result"
        case tradeDetailPositionOpen = "trade.detail.position_open"
        case tradeDetailPositionPlanned = "trade.detail.position_planned"
        case tradeDetailRoi = "trade.detail.roi"
        case tradeDetailRrMultiple = "trade.detail.rr_multiple"
        case tradeDetailCommission = "trade.detail.commission"
        case tradeDetailFunding = "trade.detail.funding"
        case tradeDetailEntryPrice = "trade.detail.entry_price"
        case tradeDetailExitPrice = "trade.detail.exit_price"
        case tradeDetailPositionSize = "trade.detail.position_size"
        case tradeDetailSlTp = "trade.detail.sl_tp"
        case tradeDetailOpened = "trade.detail.opened"
        case tradeDetailClosed = "trade.detail.closed"
        case tradeDetailDiscipline = "trade.detail.discipline"
        case tradeDetailSetupNotes = "trade.detail.setup_notes"
        case tradeDetailPostTradeAnalysis = "trade.detail.post_trade_analysis"
        case tradeDetailOpenChart = "trade.detail.open_chart"
        case tradeDetailCloseTrade = "trade.detail.close_trade"
        case tradeDetailDeleteDialogTitle = "trade.detail.delete_dialog.title"
        case tradeDetailDeleteDialogConfirm = "trade.detail.delete_dialog.confirm"
        case tradeDetailDurationInProgress = "trade.detail.duration.in_progress"
        case tradeDetailDurationPlanned = "trade.detail.duration.planned"
        case tradeDetailDurationZero = "trade.detail.duration.zero"
        case tradeDetailDurationDaysHours = "trade.detail.duration.days_hours"
        case tradeDetailDurationHoursMinutes = "trade.detail.duration.hours_minutes"
        case tradeFormCloseTitle = "trade.form.close_title"
        case tradeFormNewTitle = "trade.form.new_title"
        case tradeFormEditTitle = "trade.form.edit_title"
        case tradeFormSectionGeneral = "trade.form.section.general"
        case tradeFormAccount = "trade.form.account"
        case tradeFormSelectAccount = "trade.form.select_account"
        case tradeFormSymbol = "trade.form.symbol"
        case tradeFormDirection = "trade.form.direction"
        case tradeFormStatus = "trade.form.status"
        case tradeFormStatusPlannedHint = "trade.form.status.planned_hint"
        case tradeFormMarket = "trade.form.market"
        case tradeFormSectionExecution = "trade.form.section.execution"
        case tradeFormEntryPrice = "trade.form.entry_price"
        case tradeFormQuantity = "trade.form.quantity"
        case tradeFormExitPrice = "trade.form.exit_price"
        case tradeFormStopLoss = "trade.form.stop_loss"
        case tradeFormTakeProfit = "trade.form.take_profit"
        case tradeFormFees = "trade.form.fees"
        case tradeFormFunding = "trade.form.funding"
        case tradeFormManualPnl = "trade.form.manual_pnl"
        case tradeFormManualPnlPlaceholder = "trade.form.manual_pnl_placeholder"
        case tradeFormEntryDate = "trade.form.entry_date"
        case tradeFormExitDate = "trade.form.exit_date"
        case tradeFormSectionPsychology = "trade.form.section.psychology"
        case tradeFormTags = "trade.form.tags"
        case tradeFormDisciplineRating = "trade.form.discipline_rating"
        case tradeFormFollowedRules = "trade.form.followed_rules"
        case tradeFormSetupNotes = "trade.form.setup_notes"
        case tradeFormSetupNotesPlaceholder = "trade.form.setup_notes_placeholder"
        case tradeFormPostTradeNotes = "trade.form.post_trade_notes"
        case tradeFormPostTradeNotesPlaceholder = "trade.form.post_trade_notes_placeholder"
        case tradeFormChartUrl = "trade.form.chart_url"
        case tradeFormSubmitClose = "trade.form.submit_close"
        case tradeFormSubmitCreate = "trade.form.submit_create"
        case tradeFormSubmitUpdate = "trade.form.submit_update"
        case tradeFormErrorSymbol = "trade.form.error.symbol"
        case tradeFormErrorEntryPrice = "trade.form.error.entry_price"
        case tradeFormErrorQuantity = "trade.form.error.quantity"
        case tradeFormErrorExitOrPnl = "trade.form.error.exit_or_pnl"
    }

    private static let languageLock = OSAllocatedUnfairLock<AppLanguage>(
        initialState: {
            let saved = UserDefaults.standard.string(forKey: LanguageManager.storageKey)
            return AppLanguage(rawValue: saved ?? "") ?? .system
        }()
    )

    private static let bundleLock = OSAllocatedUnfairLock<[String: Bundle]>(initialState: [:])

    static var currentLanguage: AppLanguage {
        languageLock.withLock { $0 }
    }

    static var currentLocale: Locale {
        currentLanguage.locale
    }

    static func setCurrentLanguage(_ language: AppLanguage) {
        languageLock.withLock { $0 = language }
    }

    static func bundle(for languageCode: String) -> Bundle {
        if let cached = bundleLock.withLock({ $0[languageCode] }) {
            return cached
        }
        let resolved: Bundle
        if let path = Bundle.main.path(forResource: languageCode, ofType: "lproj"),
           let langBundle = Bundle(path: path) {
            resolved = langBundle
        } else {
            resolved = .main
        }
        bundleLock.withLock { $0[languageCode] = resolved }
        return resolved
    }

    private static let missingTranslationSentinel = "__TRADEBOOK_MISSING_TRANSLATION__"

    static func tr(_ key: Key, language: AppLanguage? = nil) -> String {
        let lang = language ?? currentLanguage
        return bundle(for: lang.resolvedCode).localizedString(forKey: key.rawValue, value: nil, table: nil)
    }

    static func tr(_ key: Key, language: AppLanguage? = nil, _ arguments: any L10nFormatArg...) -> String {
        let lang = language ?? currentLanguage
        let format = tr(key, language: lang)
        let cArgs = arguments.map(\.cVarArg)
        return String(format: format, locale: lang.locale, arguments: cArgs)
    }

    static func errorLocalizationKey(for code: String) -> String? {
        let trimmed = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        let lowercased = trimmed.lowercased()
        return lowercased.hasPrefix("error.") ? lowercased : "error.\(lowercased)"
    }

    static func localizedStringIfPresent(forKey rawKey: String, language: AppLanguage? = nil) -> String? {
        let lang = language ?? currentLanguage
        let value = bundle(for: lang.resolvedCode).localizedString(
            forKey: rawKey,
            value: missingTranslationSentinel,
            table: nil
        )
        guard value != missingTranslationSentinel, !value.isEmpty else {
            return nil
        }
        return value
    }

    static func localizedError(
        code: String?,
        params: [String: ErrorParamValue] = [:],
        fallback: String,
        language: AppLanguage? = nil
    ) -> String {
        guard let code,
              let key = errorLocalizationKey(for: code),
              let template = localizedStringIfPresent(forKey: key, language: language) else {
            return fallback
        }

        var resolved = interpolate(template, params: params)

        switch code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() {
        case BackendErrorCode.otpInvalid.rawValue:
            if let remaining = params["remaining_attempts"]?.intValue,
               remaining > 0,
               let suffixTemplate = localizedStringIfPresent(
                   forKey: "error.otp_invalid.attempts_remaining",
                   language: language
               ) {
                resolved += " " + interpolate(suffixTemplate, params: params)
            }
        case BackendErrorCode.otpSendFailed.rawValue,
             BackendErrorCode.importCsvParseError.rawValue,
             BackendErrorCode.uploadSaveFailed.rawValue:
            if let detailError = params["error"]?.stringValue,
               !detailError.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                resolved += ": \(detailError)"
            }
        default:
            break
        }

        return resolved
    }

    static func interpolate(_ template: String, params: [String: ErrorParamValue]) -> String {
        guard !params.isEmpty else { return template }
        var result = template
        for (key, value) in params {
            result = result.replacingOccurrences(of: "{\(key)}", with: value.stringValue)
        }
        return result
    }
}
