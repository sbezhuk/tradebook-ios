import Foundation

protocol DepositServiceProtocol: Sendable {
    func getDeposits(accountId: Int?, skip: Int, limit: Int) async throws -> DepositListResponse
    func createOperation(_ request: DepositCreateRequest) async throws -> Deposit
    func deleteDeposit(id: Int) async throws
}

final class DepositService: DepositServiceProtocol {
    private let apiClient: APIClient

    init(apiClient: APIClient = APIClient()) {
        self.apiClient = apiClient
    }

    func getDeposits(accountId: Int?, skip: Int = 0, limit: Int = 30) async throws -> DepositListResponse {
        var components = URLComponents()
        var items: [URLQueryItem] = [
            URLQueryItem(name: "skip", value: String(skip)),
            URLQueryItem(name: "limit", value: String(limit)),
        ]
        if let accountId {
            items.append(URLQueryItem(name: "account_id", value: String(accountId)))
        }
        components.queryItems = items
        let query = components.percentEncodedQuery.map { "?\($0)" } ?? ""
        return try await apiClient.get("/deposits\(query)", as: DepositListResponse.self)
    }

    func createOperation(_ request: DepositCreateRequest) async throws -> Deposit {
        let endpoint = request.type == DepositOperationType.withdraw.rawValue
            ? "/deposits/withdraw"
            : "/deposits"
        return try await apiClient.post(endpoint, body: request, as: Deposit.self)
    }

    func deleteDeposit(id: Int) async throws {
        try await apiClient.delete("/deposits/\(id)")
    }
}
