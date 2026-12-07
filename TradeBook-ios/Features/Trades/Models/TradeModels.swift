import Foundation

enum MarketType: String, CaseIterable, Identifiable, Codable, Sendable {
    case crypto = "CRYPTO"
    case forex = "FOREX"
    case stocks = "STOCKS"
    case futures = "FUTURES"
    case commodities = "COMMODITIES"
    case other = "OTHER"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .crypto: return "Крипто"
        case .forex: return "Форекс"
        case .stocks: return "Акції"
        case .futures: return "Фʼючерси"
        case .commodities: return "Сировина"
        case .other: return "Інше"
        }
    }
}

enum DirectionType: String, CaseIterable, Identifiable, Codable, Sendable {
    case long = "LONG"
    case short = "SHORT"

    var id: String { rawValue }

    var title: String {
        rawValue
    }
}

enum TradeStatus: String, CaseIterable, Identifiable, Codable, Sendable {
    case open = "OPEN"
    case closed = "CLOSED"
    case cancelled = "CANCELLED"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .open: return "Відкрита"
        case .closed: return "Закрита"
        case .cancelled: return "Скасована"
        }
    }
}

enum TradeSortOption: String, CaseIterable, Identifiable, Sendable {
    case dateDesc = "date_desc"
    case dateAsc = "date_asc"
    case pnlDesc = "pnl_desc"
    case pnlAsc = "pnl_asc"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dateDesc: return "Спочатку нові"
        case .dateAsc: return "Спочатку старі"
        case .pnlDesc: return "Найбільший PnL"
        case .pnlAsc: return "Найменший PnL"
        }
    }
}

struct Trade: Codable, Identifiable, Equatable, Hashable, Sendable {
    let id: Int
    let userId: Int
    let accountId: Int?
    let symbol: String
    let market: String
    let direction: String
    let status: String
    let entryDate: String
    let exitDate: String?
    let entryPrice: Double
    let exitPrice: Double?
    let quantity: Double
    let stopLoss: Double?
    let takeProfit: Double?
    let fees: Double
    let funding: Double?
    let pnl: Double
    let pnlPercentage: Double
    let rMultiple: Double?
    let tags: String?
    let setupNotes: String?
    let postTradeNotes: String?
    let disciplineRating: Int
    let followedRules: Bool
    let chartUrl: String?
    let createdAt: String
    let updatedAt: String

    var isLong: Bool {
        direction.uppercased() == "LONG"
    }

    var isOpen: Bool {
        status.uppercased() == "OPEN"
    }

    var isClosed: Bool {
        status.uppercased() == "CLOSED"
    }

    var marketTitle: String {
        MarketType(rawValue: market.uppercased())?.title ?? market
    }

    var statusTitle: String {
        TradeStatus(rawValue: status.uppercased())?.title ?? status
    }

    var tagList: [String] {
        guard let tags, !tags.isEmpty else { return [] }
        return tags
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }
}

struct TradeListResponse: Codable, Equatable, Sendable {
    let items: [Trade]
    let total: Int
}

struct TradeFilters: Equatable, Sendable {
    var symbol: String = ""
    var market: MarketType? = nil
    var direction: DirectionType? = nil
    var status: TradeStatus? = nil
    var sortBy: TradeSortOption = .dateDesc

    var isEmpty: Bool {
        symbol.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && market == nil
            && direction == nil
            && status == nil
            && sortBy == .dateDesc
    }
}

struct TradeCreateRequest: Encodable, Sendable {
    let accountId: Int?
    let symbol: String
    let market: String
    let direction: String
    let status: String
    let entryDate: String
    let exitDate: String?
    let entryPrice: Double
    let exitPrice: Double?
    let quantity: Double
    let stopLoss: Double?
    let takeProfit: Double?
    let fees: Double
    let funding: Double
    let pnl: Double?
    let tags: String
    let setupNotes: String?
    let postTradeNotes: String?
    let disciplineRating: Int
    let followedRules: Bool
    let chartUrl: String?
}

struct TradeUpdateRequest: Encodable, Sendable {
    let accountId: Int?
    let symbol: String?
    let market: String?
    let direction: String?
    let status: String?
    let entryDate: String?
    let exitDate: String?
    let entryPrice: Double?
    let exitPrice: Double?
    let quantity: Double?
    let stopLoss: Double?
    let takeProfit: Double?
    let fees: Double?
    let funding: Double?
    let pnl: Double?
    let tags: String?
    let setupNotes: String?
    let postTradeNotes: String?
    let disciplineRating: Int?
    let followedRules: Bool?
    let chartUrl: String?
}

enum TradeDateFormatter {
    static func parse(_ isoString: String?) -> Date? {
        guard let isoString, !isoString.isEmpty else { return nil }
        let withFraction = ISO8601DateFormatter()
        withFraction.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = withFraction.date(from: isoString) {
            return date
        }
        let standard = ISO8601DateFormatter()
        standard.formatOptions = [.withInternetDateTime]
        if let date = standard.date(from: isoString) {
            return date
        }
        let fallback = DateFormatter()
        fallback.locale = Locale(identifier: "en_US_POSIX")
        fallback.timeZone = TimeZone(secondsFromGMT: 0)
        fallback.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        return fallback.date(from: isoString)
    }

    static func toISOString(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        return formatter.string(from: date)
    }

    static func display(_ isoString: String?) -> String {
        guard let date = parse(isoString) else { return "—" }
        return date.formatted(date: .abbreviated, time: .shortened)
    }
}
