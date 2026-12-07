import Foundation

enum AccountPlatform: String, CaseIterable, Identifiable, Sendable {
    case hyperliquid = "HYPERLIQUID"
    case okx = "OKX"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .hyperliquid: return "Hyperliquid"
        case .okx: return "OKX"
        }
    }

    static func normalized(_ raw: String) -> AccountPlatform {
        let upper = raw.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if upper == "OKX" || upper == "BINANCE" || upper == "BYBIT" {
            return .okx
        }
        return .hyperliquid
    }
}

enum AccountType: String, CaseIterable, Identifiable, Sendable {
    case personal = "PERSONAL"
    case futures = "FUTURES"
    case spot = "SPOT"
    case prop = "PROP"
    case demo = "DEMO"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .personal: return "Основний"
        case .futures: return "Фʼючерси"
        case .spot: return "Спот"
        case .prop: return "Prop-рахунок"
        case .demo: return "Демо / Тест"
        }
    }

    static func displayTitle(for raw: String) -> String {
        AccountType(rawValue: raw.uppercased())?.title ?? raw
    }
}

struct TradingAccount: Codable, Identifiable, Equatable, Sendable {
    let id: Int
    let userId: Int
    let name: String
    let platform: String
    let accountType: String
    let currency: String
    let color: String
    let isDefault: Bool
    let createdAt: String
    let tradesCount: Int
    let openTrades: Int
    let totalPnl: Double
    let tradePnl: Double?
    let fundingPnl: Double?
    let totalDeposits: Double
    let currentBalance: Double

    var platformDisplay: String {
        let upper = platform.uppercased()
        switch upper {
        case "HYPERLIQUID", "CUSTOM": return "Hyperliquid"
        case "OKX", "BINANCE", "BYBIT": return "OKX"
        case "PROP": return "Prop Firm"
        default: return platform
        }
    }

    var accountTypeDisplay: String {
        AccountType.displayTitle(for: accountType)
    }
}

struct AccountListResponse: Codable, Equatable, Sendable {
    let items: [TradingAccount]
    let total: Int
}

struct AccountCreateRequest: Encodable, Sendable {
    let name: String
    let platform: String
    let accountType: String
    let currency: String
    let color: String
    let isDefault: Bool
}

struct AccountUpdateRequest: Encodable, Sendable {
    let name: String?
    let platform: String?
    let accountType: String?
    let currency: String?
    let color: String?
    let isDefault: Bool?
}

struct DeleteTradesResponse: Decodable, Equatable, Sendable {
    let deletedCount: Int
}

enum AccountColorPresets {
    static let all: [String] = [
        "#c49bff",
        "#60a5fa",
        "#34d399",
        "#fbbf24",
        "#f472b6",
        "#fb7185",
    ]
}
