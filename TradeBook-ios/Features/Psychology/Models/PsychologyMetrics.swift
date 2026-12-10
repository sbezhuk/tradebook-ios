import Foundation

enum PsychologyFilter: String, CaseIterable, Identifiable, Sendable {
    case all
    case followed
    case broken

    var id: String { rawValue }

    var titleKey: L10n.Key {
        switch self {
        case .all: return .psychologyFilterAll
        case .followed: return .psychologyFilterFollowed
        case .broken: return .psychologyFilterBroken
        }
    }

    var title: String {
        L10n.tr(titleKey)
    }
}

struct PsychologySummary: Equatable, Sendable {
    let disciplineRate: Double
    let followedPnl: Double
    let brokenPnl: Double
    let brokenTradesCount: Int
    let averageRating: Double
    let totalTradesCount: Int

    static func compute(from trades: [Trade], summaryStats: SummaryStats?) -> PsychologySummary {
        let closed = trades.filter(\.isClosed)
        let followed = closed.filter(\.followedRules)
        let broken = closed.filter { !$0.followedRules }

        let followedPnl = followed.reduce(0) { $0 + $1.pnl }
        let brokenPnl = broken.reduce(0) { $0 + $1.pnl }

        let computedRate: Double = {
            if let summaryStats {
                return summaryStats.ruleDisciplineRate
            }
            guard !closed.isEmpty else { return 100.0 }
            return (Double(followed.count) / Double(closed.count)) * 100.0
        }()

        let avgRating: Double = {
            guard !trades.isEmpty else { return 5.0 }
            let sum = trades.reduce(0) { $0 + max(1, min(5, $1.disciplineRating)) }
            return Double(sum) / Double(trades.count)
        }()

        return PsychologySummary(
            disciplineRate: computedRate,
            followedPnl: followedPnl,
            brokenPnl: brokenPnl,
            brokenTradesCount: broken.count,
            averageRating: avgRating,
            totalTradesCount: trades.count
        )
    }

    static func tradesWithNotes(from trades: [Trade], filter: PsychologyFilter) -> [Trade] {
        trades.filter { trade in
            let hasSetup = !(trade.setupNotes?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
            let hasPost = !(trade.postTradeNotes?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
            guard hasSetup || hasPost else { return false }

            switch filter {
            case .all:
                return true
            case .followed:
                return trade.followedRules
            case .broken:
                return !trade.followedRules
            }
        }
    }
}
