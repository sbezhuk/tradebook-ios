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
    static let weekdayHeaders = ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Нд"]

    private static let monthNominative = [
        "Січень", "Лютий", "Березень", "Квітень", "Травень", "Червень",
        "Липень", "Серпень", "Вересень", "Жовтень", "Листопад", "Грудень",
    ]

    private static let dayKeyFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    static func monthTitle(year: Int, month: Int) -> String {
        guard (1...12).contains(month) else { return "\(year)" }
        return "\(monthNominative[month - 1]) \(year)"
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
        let sign = value > 0 ? "+" : (value < 0 ? "-" : "")
        let absVal = abs(value)

        if absVal >= 100_000 {
            return String(format: "%@$%.0fk", sign, absVal / 1000)
        } else if absVal >= 1000 {
            return String(format: "%@$%.1fk", sign, absVal / 1000)
        } else if absVal >= 100 {
            return String(format: "%@$%.0f", sign, absVal.rounded())
        } else if absVal > 0 {
            if absVal.truncatingRemainder(dividingBy: 1) == 0 {
                return String(format: "%@$%.0f", sign, absVal)
            }
            return String(format: "%@$%.2f", sign, absVal)
        }
        return "$0"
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
}
