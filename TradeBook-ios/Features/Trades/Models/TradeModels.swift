import Foundation

enum MarketType: String, CaseIterable, Identifiable, Codable, Sendable {
    case crypto = "CRYPTO"
    case forex = "FOREX"
    case stocks = "STOCKS"
    case futures = "FUTURES"
    case commodities = "COMMODITIES"
    case other = "OTHER"

    var id: String { rawValue }

    var titleKey: L10n.Key {
        switch self {
        case .crypto: return .tradeMarketCrypto
        case .forex: return .tradeMarketForex
        case .stocks: return .tradeMarketStocks
        case .futures: return .tradeMarketFutures
        case .commodities: return .tradeMarketCommodities
        case .other: return .tradeMarketOther
        }
    }

    var title: String {
        L10n.tr(titleKey)
    }
}

enum DirectionType: String, CaseIterable, Identifiable, Codable, Sendable {
    case long = "LONG"
    case short = "SHORT"

    var id: String { rawValue }

    var titleKey: L10n.Key {
        switch self {
        case .long: return .tradeDirectionLong
        case .short: return .tradeDirectionShort
        }
    }

    var title: String {
        L10n.tr(titleKey)
    }
}

enum TradeStatus: String, CaseIterable, Identifiable, Codable, Sendable {
    case open = "OPEN"
    case closed = "CLOSED"
    case cancelled = "CANCELLED"
    case planned = "PLANNED"

    var id: String { rawValue }

    var titleKey: L10n.Key {
        switch self {
        case .open: return .tradeStatusOpen
        case .closed: return .tradeStatusClosed
        case .cancelled: return .tradeStatusCancelled
        case .planned: return .tradeStatusPlanned
        }
    }

    var title: String {
        L10n.tr(titleKey)
    }
}

enum TradeSortOption: String, CaseIterable, Identifiable, Sendable {
    case dateDesc = "date_desc"
    case dateAsc = "date_asc"
    case pnlDesc = "pnl_desc"
    case pnlAsc = "pnl_asc"

    var id: String { rawValue }

    var titleKey: L10n.Key {
        switch self {
        case .dateDesc: return .tradeSortDateDesc
        case .dateAsc: return .tradeSortDateAsc
        case .pnlDesc: return .tradeSortPnlDesc
        case .pnlAsc: return .tradeSortPnlAsc
        }
    }

    var title: String {
        L10n.tr(titleKey)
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

    var isPlanned: Bool {
        status.uppercased() == "PLANNED"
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
    var month: String? = nil
    var date: String? = nil

    var isEmpty: Bool {
        symbol.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && market == nil
            && direction == nil
            && status == nil
            && sortBy == .dateDesc
            && month == nil
            && date == nil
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
    private static let isoWithFraction: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()

    private static let isoStandard: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    private static let isoNoZone: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(secondsFromGMT: 0)
        f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        return f
    }()

    static func parse(_ isoString: String?) -> Date? {
        guard let isoString, !isoString.isEmpty else { return nil }
        if let date = isoWithFraction.date(from: isoString) {
            return date
        }
        if let date = isoStandard.date(from: isoString) {
            return date
        }
        return isoNoZone.date(from: isoString)
    }

    static func toISOString(_ date: Date) -> String {
        isoStandard.string(from: date)
    }

    static func display(_ isoString: String?, locale: Locale = L10n.currentLocale) -> String {
        guard let date = parse(isoString) else { return "—" }
        return date.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened, locale: locale))
    }
}

enum TradeFormatters {
    private static let currencyFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .currency
        f.currencyCode = "USD"
        f.currencySymbol = "$"
        f.minimumFractionDigits = 2
        f.maximumFractionDigits = 2
        return f
    }()

    static func currency(_ value: Double) -> String {
        currencyFormatter.string(from: NSNumber(value: value)) ?? String(format: "$%.2f", value)
    }

    static func signedCurrency(_ value: Double) -> String {
        let normalized = abs(value) < 0.005 ? 0 : value
        let formatted = currencyFormatter.string(from: NSNumber(value: abs(normalized))) ?? String(format: "$%.2f", abs(normalized))
        if normalized > 0 {
            return "+\(formatted)"
        } else if normalized < 0 {
            return "-\(formatted)"
        }
        return formatted
    }

    static func price(_ value: Double) -> String {
        if abs(value) >= 1000 {
            return String(format: "%.2f", value)
        } else if abs(value) >= 1 {
            return String(format: "%.4f", value)
        }
        return String(format: "%.6f", value)
    }

    static func quantity(_ value: Double) -> String {
        if value == value.rounded() {
            return String(format: "%.0f", value)
        }
        return String(format: "%.4f", value)
    }
}
