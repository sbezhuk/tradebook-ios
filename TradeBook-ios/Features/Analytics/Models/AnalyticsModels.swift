import Foundation

struct SummaryStats: Codable, Equatable, Sendable {
    let totalTrades: Int
    let winningTrades: Int
    let losingTrades: Int
    let breakevenTrades: Int
    let openTrades: Int
    let winRate: Double
    let totalPnl: Double
    let grossProfit: Double
    let grossLoss: Double
    let profitFactor: Double
    let averageTrade: Double
    let averageWin: Double
    let averageLoss: Double
    let bestTrade: Double
    let worstTrade: Double
    let maxConsecutiveWins: Int
    let maxConsecutiveLosses: Int
    let ruleDisciplineRate: Double
    let periodDeposits: Double
    let periodCumulativeDeposits: Double
    let periodDepositGrowthPct: Double?
}

struct EquityPoint: Codable, Identifiable, Equatable, Sendable {
    let date: String
    let tradeId: Int
    let symbol: String
    let pnl: Double
    let cumulativePnl: Double

    var id: String { "\(tradeId)-\(date)" }
}

struct BalancePoint: Codable, Identifiable, Equatable, Sendable {
    let date: String
    let eventType: String
    let label: String
    let delta: Double
    let balance: Double
    let depositsTotal: Double
    let growthPct: Double?

    var id: String { "\(eventType)-\(date)-\(label)" }
}

struct BreakdownItem: Codable, Identifiable, Equatable, Sendable {
    let name: String
    let tradesCount: Int
    let winRate: Double
    let totalPnl: Double

    var id: String { name }
}

struct DailyActivityItem: Codable, Identifiable, Equatable, Sendable {
    let date: String
    let tradesCount: Int
    let totalPnl: Double
    let winningTrades: Int?
    let losingTrades: Int?
    let breakevenTrades: Int?
    let winRate: Double?
    let profitFactor: Double?
    let grossProfit: Double?
    let grossLoss: Double?
    let bestTrade: Double?
    let worstTrade: Double?
    let totalFees: Double?
    let volume: Double?

    var id: String { date }
}

struct MonthlySummaryItem: Codable, Identifiable, Equatable, Sendable {
    let month: String
    let label: String
    let tradesCount: Int
    let winningTrades: Int
    let losingTrades: Int
    let winRate: Double
    let totalPnl: Double
    let profitFactor: Double
    let depositsAmount: Double
    let cumulativeDeposits: Double
    let depositGrowthPct: Double?

    var id: String { month }
}

struct AnalyticsResponse: Codable, Equatable, Sendable {
    let overallTotalPnl: Double
    let overallTradePnl: Double
    let overallFundingPnl: Double
    let overallTotalTrades: Int
    let totalDeposits: Double
    let currentBalance: Double
    let overallDepositGrowthPct: Double?
    let selectedMonth: String?
    let availableMonths: [MonthlySummaryItem]
    let summary: SummaryStats
    let equityCurve: [EquityPoint]
    let balanceCurve: [BalancePoint]
    let byMarket: [BreakdownItem]
    let byDirection: [BreakdownItem]
    let byTag: [BreakdownItem]
    let bySymbol: [BreakdownItem]
    let byDayOfWeek: [BreakdownItem]
    let dailyActivity: [DailyActivityItem]
}
