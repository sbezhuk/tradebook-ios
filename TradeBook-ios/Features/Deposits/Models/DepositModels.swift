import Foundation

enum DepositOperationType: String, CaseIterable, Identifiable, Sendable {
    case deposit
    case withdraw

    var id: String { rawValue }

    var titleKey: L10n.Key {
        switch self {
        case .deposit: return .depositsTypeDeposit
        case .withdraw: return .depositsTypeWithdraw
        }
    }

    var title: String {
        L10n.tr(titleKey)
    }
}

enum DepositHistoryFilter: String, CaseIterable, Identifiable, Sendable {
    case all
    case deposits
    case withdrawals

    var id: String { rawValue }

    var titleKey: L10n.Key {
        switch self {
        case .all: return .depositsFilterAll
        case .deposits: return .depositsFilterDeposits
        case .withdrawals: return .depositsFilterWithdrawals
        }
    }

    var title: String {
        L10n.tr(titleKey)
    }
}

struct Deposit: Codable, Identifiable, Equatable, Sendable {
    let id: Int
    let userId: Int
    let accountId: Int?
    let amount: Double
    let depositDate: String
    let note: String?
    let createdAt: String
    let type: String?

    var isWithdrawal: Bool {
        amount < 0 || type?.lowercased() == "withdraw"
    }
}

struct DepositListResponse: Codable, Equatable, Sendable {
    let items: [Deposit]
    let totalAmount: Double
    let count: Int
    let totalDeposited: Double?
    let totalWithdrawn: Double?
}

struct DepositCreateRequest: Encodable, Sendable {
    let amount: Double
    let depositDate: String
    let note: String?
    let accountId: Int?
    let type: String
}
