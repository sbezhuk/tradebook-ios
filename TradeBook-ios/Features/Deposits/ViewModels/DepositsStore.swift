import Foundation
import Observation

@Observable
@MainActor
final class DepositsStore {
    private(set) var deposits: [Deposit] = []
    private(set) var totalCount = 0
    private(set) var totalAmount: Double = 0
    private(set) var totalDeposited: Double = 0
    private(set) var totalWithdrawn: Double = 0
    private(set) var isLoading = false
    private(set) var isLoadingMore = false
    var errorMessage: String?

    private let depositService: DepositServiceProtocol
    private let pageSize = 30

    init(depositService: DepositServiceProtocol = DepositService()) {
        self.depositService = depositService
    }

    var hasMore: Bool {
        deposits.count < totalCount
    }

    func filteredDeposits(by filter: DepositHistoryFilter) -> [Deposit] {
        switch filter {
        case .all:
            return deposits
        case .deposits:
            return deposits.filter { !$0.isWithdrawal }
        case .withdrawals:
            return deposits.filter(\.isWithdrawal)
        }
    }

    func loadDeposits(accountId: Int?) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let response = try await depositService.getDeposits(accountId: accountId, skip: 0, limit: pageSize)
            deposits = response.items
            totalCount = response.count
            totalAmount = response.totalAmount
            totalDeposited = response.totalDeposited ?? deposits.filter { $0.amount > 0 }.reduce(0) { $0 + $1.amount }
            totalWithdrawn = response.totalWithdrawn ?? abs(deposits.filter { $0.amount < 0 }.reduce(0) { $0 + $1.amount })
        } catch {
            if !error.isCancellationError {
                errorMessage = error.localizedDescription
            }
        }
    }

    func loadMore(accountId: Int?) async {
        guard hasMore, !isLoading, !isLoadingMore else { return }
        isLoadingMore = true
        defer { isLoadingMore = false }

        do {
            let response = try await depositService.getDeposits(
                accountId: accountId,
                skip: deposits.count,
                limit: pageSize
            )
            let existingIds = Set(deposits.map(\.id))
            let newItems = response.items.filter { !existingIds.contains($0.id) }
            deposits.append(contentsOf: newItems)
            totalCount = response.count
            totalAmount = response.totalAmount
            totalDeposited = response.totalDeposited ?? deposits.filter { $0.amount > 0 }.reduce(0) { $0 + $1.amount }
            totalWithdrawn = response.totalWithdrawn ?? abs(deposits.filter { $0.amount < 0 }.reduce(0) { $0 + $1.amount })
        } catch {
            if !error.isCancellationError {
                errorMessage = error.localizedDescription
            }
        }
    }

    func createOperation(
        type: DepositOperationType,
        amount: Double,
        date: Date,
        note: String?,
        accountId: Int?
    ) async throws {
        let request = DepositCreateRequest(
            amount: abs(amount),
            depositDate: TradeDateFormatter.toISOString(date),
            note: note?.isEmpty == true ? nil : note,
            accountId: accountId,
            type: type.rawValue
        )
        _ = try await depositService.createOperation(request)
    }

    func deleteDeposit(id: Int) async throws {
        try await depositService.deleteDeposit(id: id)
        deposits.removeAll { $0.id == id }
        totalCount = max(0, totalCount - 1)
    }

    func reset() {
        deposits = []
        totalCount = 0
        totalAmount = 0
        totalDeposited = 0
        totalWithdrawn = 0
        errorMessage = nil
    }
}
