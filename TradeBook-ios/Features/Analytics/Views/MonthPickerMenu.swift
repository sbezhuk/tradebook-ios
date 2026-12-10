import SwiftUI

struct MonthPickerMenu: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(LanguageManager.self) private var languageManager
    let analyticsStore: AnalyticsStore
    let accountId: Int?

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)
        let months = analyticsStore.analytics?.availableMonths ?? []

        Menu {
            Button {
                Task {
                    await analyticsStore.selectMonth("", accountId: accountId)
                }
            } label: {
                HStack {
                    Text(languageManager.tr(.analyticsAllMonths))
                    if analyticsStore.selectedMonth == "" {
                        Image(systemName: "checkmark")
                    }
                }
            }

            ForEach(months) { item in
                Button {
                    Task {
                        await analyticsStore.selectMonth(item.month, accountId: accountId)
                    }
                } label: {
                    HStack {
                        let monthTitle = CalendarHelper.monthTitle(fromMonthKey: item.month, fallback: item.label, language: languageManager.language)
                        Text("\(monthTitle) (\(item.tradesCount))")
                        if analyticsStore.selectedMonth == item.month {
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "calendar")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(palette.accent)

                Text(analyticsStore.activeMonthLabel(language: languageManager.language))
                    .font(TradeTypography.label.weight(.semibold))
                    .foregroundStyle(palette.primaryText)
                    .lineLimit(1)

                Image(systemName: "chevron.down")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(palette.mutedText)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(palette.inputBackground, in: Capsule())
            .overlay {
                Capsule().strokeBorder(palette.inputBorder, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
    }
}
