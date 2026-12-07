import Foundation

protocol AccountServiceProtocol: Sendable {
    func getAccounts() async throws -> AccountListResponse
    func createAccount(_ request: AccountCreateRequest) async throws -> TradingAccount
    func updateAccount(id: Int, request: AccountUpdateRequest) async throws -> TradingAccount
    func deleteAccount(id: Int, deleteData: Bool) async throws
    func clearAccountTrades(accountId: Int) async throws -> DeleteTradesResponse
}

final class AccountService: AccountServiceProtocol {
    private let apiClient: APIClient

    init(apiClient: APIClient = APIClient()) {
        self.apiClient = apiClient
    }

    func getAccounts() async throws -> AccountListResponse {
        try await apiClient.get("/accounts", as: AccountListResponse.self)
    }

    func createAccount(_ request: AccountCreateRequest) async throws -> TradingAccount {
        try await apiClient.post("/accounts", body: request, as: TradingAccount.self)
    }

    func updateAccount(id: Int, request: AccountUpdateRequest) async throws -> TradingAccount {
        try await apiClient.put("/accounts/\(id)", body: request, as: TradingAccount.self)
    }

    func deleteAccount(id: Int, deleteData: Bool) async throws {
        let flag = deleteData ? "true" : "false"
        try await apiClient.delete("/accounts/\(id)?delete_data=\(flag)")
    }

    func clearAccountTrades(accountId: Int) async throws -> DeleteTradesResponse {
        try await apiClient.delete("/trades?account_id=\(accountId)", as: DeleteTradesResponse.self)
    }
}
