import Foundation
import Observation

@Observable
@MainActor
final class AccountsStore {
    private static let activeAccountStorageKey = "tradebook_active_account_id"

    private(set) var accounts: [TradingAccount] = []
    private(set) var total = 0
    private(set) var isLoading = false
    private(set) var isLoadingMore = false
    var errorMessage: String?

    var activeAccountId: Int? {
        didSet {
            if let activeAccountId {
                UserDefaults.standard.set(activeAccountId, forKey: Self.activeAccountStorageKey)
            } else {
                UserDefaults.standard.removeObject(forKey: Self.activeAccountStorageKey)
            }
        }
    }

    private let accountService: AccountServiceProtocol
    private let pageSize = 30

    var hasMore: Bool {
        accounts.count < total
    }

    init(accountService: AccountServiceProtocol = AccountService()) {
        self.accountService = accountService
        let saved = UserDefaults.standard.integer(forKey: Self.activeAccountStorageKey)
        self.activeAccountId = saved > 0 ? saved : nil
    }

    var activeAccount: TradingAccount? {
        guard let activeAccountId else { return nil }
        return accounts.first { $0.id == activeAccountId }
    }

    var displayedBalance: Double {
        if let activeAccount {
            return activeAccount.currentBalance
        }
        return accounts.reduce(0) { $0 + $1.currentBalance }
    }

    var displayedPnl: Double {
        if let activeAccount {
            return activeAccount.totalPnl
        }
        return accounts.reduce(0) { $0 + $1.totalPnl }
    }

    var displayedDeposits: Double {
        if let activeAccount {
            return activeAccount.totalDeposits
        }
        return accounts.reduce(0) { $0 + $1.totalDeposits }
    }

    var displayedTradesCount: Int {
        if let activeAccount {
            return activeAccount.tradesCount
        }
        return accounts.reduce(0) { $0 + $1.tradesCount }
    }

    var displayedOpenTradesCount: Int {
        if let activeAccount {
            return activeAccount.openTrades
        }
        return accounts.reduce(0) { $0 + $1.openTrades }
    }

    func selectAccount(_ id: Int?) {
        activeAccountId = id
    }

    func loadAccounts() async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let response = try await accountService.getAccounts(skip: 0, limit: pageSize)
            accounts = response.items
            total = response.total
            if let currentId = activeAccountId, !accounts.contains(where: { $0.id == currentId }) {
                activeAccountId = nil
            }
        } catch {
            if !error.isCancellationError {
                errorMessage = error.localizedDescription
            }
        }
    }

    func loadMore() async {
        guard hasMore, !isLoading, !isLoadingMore else { return }
        isLoadingMore = true
        defer { isLoadingMore = false }

        do {
            let response = try await accountService.getAccounts(skip: accounts.count, limit: pageSize)
            let existingIds = Set(accounts.map(\.id))
            let newItems = response.items.filter { !existingIds.contains($0.id) }
            accounts.append(contentsOf: newItems)
            total = response.total
        } catch {
            if !error.isCancellationError {
                errorMessage = error.localizedDescription
            }
        }
    }

    func createAccount(
        name: String,
        platform: AccountPlatform,
        accountType: AccountType,
        color: String,
        isDefault: Bool
    ) async throws {
        let request = AccountCreateRequest(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            platform: platform.rawValue,
            accountType: accountType.rawValue,
            currency: "USD",
            color: color,
            isDefault: isDefault
        )
        let created = try await accountService.createAccount(request)
        await loadAccounts()
        activeAccountId = created.id
    }

    func updateAccount(
        id: Int,
        name: String,
        platform: AccountPlatform,
        accountType: AccountType,
        color: String,
        isDefault: Bool
    ) async throws {
        let request = AccountUpdateRequest(
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            platform: platform.rawValue,
            accountType: accountType.rawValue,
            currency: nil,
            color: color,
            isDefault: isDefault
        )
        _ = try await accountService.updateAccount(id: id, request: request)
        await loadAccounts()
    }

    func deleteAccount(id: Int, deleteData: Bool) async throws {
        try await accountService.deleteAccount(id: id, deleteData: deleteData)
        if activeAccountId == id {
            activeAccountId = nil
        }
        await loadAccounts()
    }

    func clearAccountTrades(id: Int) async throws -> Int {
        let res = try await accountService.clearAccountTrades(accountId: id)
        await loadAccounts()
        return res.deletedCount
    }

    func reset() {
        accounts = []
        activeAccountId = nil
        errorMessage = nil
    }
}
