import Foundation
import Observation

@Observable
@MainActor
final class AnalyticsStore {
    private(set) var analytics: AnalyticsResponse?
    private(set) var isLoading = false
    var errorMessage: String?

    /// `nil` = let backend auto-select latest month on first load; `""` = All time; `"YYYY-MM"` = specific month
    var selectedMonth: String? = nil

    private let analyticsService: AnalyticsServiceProtocol

    init(analyticsService: AnalyticsServiceProtocol = AnalyticsService()) {
        self.analyticsService = analyticsService
    }

    var activeMonthLabel: String {
        activeMonthLabel(language: nil)
    }

    func activeMonthLabel(language: AppLanguage?) -> String {
        guard let selectedMonth, !selectedMonth.isEmpty else {
            if selectedMonth == "" {
                return L10n.tr(.analyticsAllMonths, language: language)
            }
            if let serverMonth = analytics?.selectedMonth,
               let match = analytics?.availableMonths.first(where: { $0.month == serverMonth }) {
                return CalendarHelper.monthTitle(fromMonthKey: match.month, fallback: match.label, language: language)
            }
            return L10n.tr(.analyticsAllMonths, language: language)
        }
        if let match = analytics?.availableMonths.first(where: { $0.month == selectedMonth }) {
            return CalendarHelper.monthTitle(fromMonthKey: match.month, fallback: match.label, language: language)
        }
        return CalendarHelper.monthTitle(fromMonthKey: selectedMonth, language: language)
    }

    func selectMonth(_ month: String?, accountId: Int?) async {
        selectedMonth = month
        await loadAnalytics(accountId: accountId)
    }

    func loadAnalytics(accountId: Int?) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let monthParam: String? = (selectedMonth == "") ? nil : selectedMonth
            let response = try await analyticsService.getAnalytics(month: monthParam, accountId: accountId)
            analytics = response
            if selectedMonth == nil, let serverMonth = response.selectedMonth {
                selectedMonth = serverMonth
            }
        } catch {
            if !error.isCancellationError {
                errorMessage = error.localizedDescription
            }
        }
    }

    func reset() {
        analytics = nil
        selectedMonth = nil
        errorMessage = nil
    }
}
