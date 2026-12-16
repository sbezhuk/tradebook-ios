import Foundation

struct CalendarDayStats: Equatable, Sendable {
    let dateKey: String
    let pnl: Double
    let tradesCount: Int
    let winningTrades: Int
    let losingTrades: Int
    let winRate: Double
    let grossProfit: Double
    let grossLoss: Double
}

struct CalendarDaySlot: Identifiable, Equatable, Sendable {
    let id: String
    let dayNumber: Int?
    let dateKey: String?
    let isToday: Bool
    let stats: CalendarDayStats?
}

enum CalendarHelper {
    static let weekdayHeaderKeys: [L10n.Key] = [
        .calendarWeekdayMon, .calendarWeekdayTue, .calendarWeekdayWed,
        .calendarWeekdayThu, .calendarWeekdayFri, .calendarWeekdaySat,
        .calendarWeekdaySun
    ]

    static var weekdayHeaders: [String] {
        weekdayHeaderKeys.map { L10n.tr($0) }
    }

    private static let monthKeys: [L10n.Key] = [
        .calendarMonth1, .calendarMonth2, .calendarMonth3,
        .calendarMonth4, .calendarMonth5, .calendarMonth6,
        .calendarMonth7, .calendarMonth8, .calendarMonth9,
        .calendarMonth10, .calendarMonth11, .calendarMonth12,
    ]

    private static let dayKeyFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func monthTitle(year: Int, month: Int, language: AppLanguage? = nil) -> String {
        guard (1...12).contains(month) else { return "\(year)" }
        return "\(L10n.tr(monthKeys[month - 1], language: language)) \(year)"
    }

    static func monthTitle(fromMonthKey key: String, fallback: String? = nil, language: AppLanguage? = nil) -> String {
        if let parsed = parseMonthKey(key) {
            return monthTitle(year: parsed.year, month: parsed.month, language: language)
        }
        return fallback ?? key
    }

    static func localizedWeekdayName(_ raw: String, language: AppLanguage? = nil) -> String {
        let normalized = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()
            .replacingOccurrences(of: "ʼ", with: "'")

        let key: L10n.Key? = switch normalized {
        case "понеділок", "monday": .calendarWeekdayMonday
        case "вівторок", "tuesday": .calendarWeekdayTuesday
        case "середа", "wednesday": .calendarWeekdayWednesday
        case "четвер", "thursday": .calendarWeekdayThursday
        case "п'ятниця", "friday": .calendarWeekdayFriday
        case "субота", "saturday": .calendarWeekdaySaturday
        case "неділя", "sunday": .calendarWeekdaySunday
        case "пн", "mon": .calendarWeekdayMon
        case "вт", "tue": .calendarWeekdayTue
        case "ср", "wed": .calendarWeekdayWed
        case "чт", "thu": .calendarWeekdayThu
        case "пт", "fri": .calendarWeekdayFri
        case "сб", "sat": .calendarWeekdaySat
        case "нд", "sun": .calendarWeekdaySun
        default: nil
        }

        guard let key else { return raw }
        return L10n.tr(key, language: language)
    }

    static func monthKey(year: Int, month: Int) -> String {
        String(format: "%04d-%02d", year, month)
    }

    static func parseMonthKey(_ key: String) -> (year: Int, month: Int)? {
        let parts = key.split(separator: "-")
        guard parts.count == 2,
              let year = Int(parts[0]),
              let month = Int(parts[1]),
              (1...12).contains(month) else {
            return nil
        }
        return (year, month)
    }

    static func todayKey() -> String {
        dayKeyFormatter.string(from: Date())
    }

    static func dateKey(fromTrade trade: Trade) -> String? {
        let raw = trade.exitDate ?? trade.entryDate
        guard let date = TradeDateFormatter.parse(raw) else { return nil }
        return dayKeyFormatter.string(from: date)
    }

    static func formatCompactCellPnl(_ value: Double) -> String {
        let normalized = abs(value) < 0.005 ? 0 : value
        guard normalized != 0 else { return "$0" }

        let sign = normalized > 0 ? "+" : "-"
        let absVal = abs(normalized)

        if absVal >= 100_000 {
            return String(format: "%@$%.0fk", sign, absVal / 1000)
        } else if absVal >= 1000 {
            return String(format: "%@$%.1fk", sign, absVal / 1000)
        } else if absVal >= 100 {
            return String(format: "%@$%.0f", sign, absVal.rounded())
        } else if absVal.truncatingRemainder(dividingBy: 1) == 0 {
            return String(format: "%@$%.0f", sign, absVal)
        }
        return String(format: "%@$%.2f", sign, absVal)
    }

    static func buildGrid(
        year: Int,
        month: Int,
        statsByDate: [String: CalendarDayStats]
    ) -> [CalendarDaySlot] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.firstWeekday = 2 // Monday

        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = 1

        guard let firstOfMonth = calendar.date(from: components),
              let daysRange = calendar.range(of: .day, in: .month, for: firstOfMonth) else {
            return []
        }

        // Convert Apple weekday (1=Sun..7=Sat) to Monday-first offset (0=Mon..6=Sun)
        let weekday = calendar.component(.weekday, from: firstOfMonth)
        let leadingEmpty = (weekday + 5) % 7
        let today = todayKey()

        var slots: [CalendarDaySlot] = []
        for i in 0..<leadingEmpty {
            slots.append(CalendarDaySlot(id: "empty-head-\(i)", dayNumber: nil, dateKey: nil, isToday: false, stats: nil))
        }

        for day in daysRange {
            let key = String(format: "%04d-%02d-%02d", year, month, day)
            slots.append(
                CalendarDaySlot(
                    id: key,
                    dayNumber: day,
                    dateKey: key,
                    isToday: key == today,
                    stats: statsByDate[key]
                )
            )
        }

        let remainder = slots.count % 7
        if remainder != 0 {
            for i in 0..<(7 - remainder) {
                slots.append(CalendarDaySlot(id: "empty-tail-\(i)", dayNumber: nil, dateKey: nil, isToday: false, stats: nil))
            }
        }

        return slots
    }

    static func buildDailyStatsMap(
        dailyActivity: [DailyActivityItem]?,
        closedTradesForMonth: [Trade] = [],
        useTradesAsPrimary: Bool = false
    ) -> [String: CalendarDayStats] {
        var map: [String: CalendarDayStats] = [:]

        if !useTradesAsPrimary, let dailyActivity {
            for item in dailyActivity {
                map[item.date] = CalendarDayStats(
                    dateKey: item.date,
                    pnl: item.totalPnl,
                    tradesCount: item.tradesCount,
                    winningTrades: item.winningTrades ?? 0,
                    losingTrades: item.losingTrades ?? 0,
                    winRate: item.winRate ?? 0,
                    grossProfit: item.grossProfit ?? 0,
                    grossLoss: item.grossLoss ?? 0
                )
            }
            return map
        }

        let grouped = Dictionary(grouping: closedTradesForMonth.filter(\.isClosed)) { trade in
            dateKey(fromTrade: trade) ?? ""
        }
        for (dateKey, dayTrades) in grouped where !dateKey.isEmpty {
            let pnlSum = dayTrades.reduce(0) { $0 + $1.pnl }
            let wins = dayTrades.filter { $0.pnl > 0 }
            let losses = dayTrades.filter { $0.pnl < 0 }
            let gp = wins.reduce(0) { $0 + $1.pnl }
            let gl = abs(losses.reduce(0) { $0 + $1.pnl })
            let wr = dayTrades.isEmpty ? 0 : (Double(wins.count) / Double(dayTrades.count)) * 100.0

            map[dateKey] = CalendarDayStats(
                dateKey: dateKey,
                pnl: pnlSum,
                tradesCount: dayTrades.count,
                winningTrades: wins.count,
                losingTrades: losses.count,
                winRate: wr,
                grossProfit: gp,
                grossLoss: gl
            )
        }

        return map
    }
}
