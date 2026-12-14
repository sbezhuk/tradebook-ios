import Foundation

protocol TradeServiceProtocol: Sendable {
    func getTrades(
        accountId: Int?,
        filters: TradeFilters,
        skip: Int,
        limit: Int
    ) async throws -> TradeListResponse
    func getTrade(id: Int) async throws -> Trade
    func createTrade(_ request: TradeCreateRequest) async throws -> Trade
    func updateTrade(id: Int, request: TradeUpdateRequest) async throws -> Trade
    func deleteTrade(id: Int) async throws
}

final class TradeService: TradeServiceProtocol {
    private let apiClient: APIClient

    init(apiClient: APIClient = APIClient()) {
        self.apiClient = apiClient
    }

    func getTrades(
        accountId: Int?,
        filters: TradeFilters,
        skip: Int,
        limit: Int
    ) async throws -> TradeListResponse {
        var components = URLComponents()
        var items: [URLQueryItem] = [
            URLQueryItem(name: "skip", value: String(skip)),
            URLQueryItem(name: "limit", value: String(limit)),
            URLQueryItem(name: "sort_by", value: filters.sortBy.rawValue),
        ]

        if let accountId {
            items.append(URLQueryItem(name: "account_id", value: String(accountId)))
        }
        let cleanSymbol = filters.symbol.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanSymbol.isEmpty {
            items.append(URLQueryItem(name: "symbol", value: cleanSymbol))
        }
        if let market = filters.market {
            items.append(URLQueryItem(name: "market", value: market.rawValue))
        }
        if let direction = filters.direction {
            items.append(URLQueryItem(name: "direction", value: direction.rawValue))
        }
        if let status = filters.status {
            items.append(URLQueryItem(name: "status", value: status.rawValue))
        }
        if let month = filters.month, !month.isEmpty {
            items.append(URLQueryItem(name: "month", value: month))
        }
        if let date = filters.date, !date.isEmpty {
            items.append(URLQueryItem(name: "date", value: date))
        }

        components.queryItems = items
        let query = components.percentEncodedQuery.map { "?\($0)" } ?? ""
        return try await apiClient.get("/trades\(query)", as: TradeListResponse.self)
    }

    func getTrade(id: Int) async throws -> Trade {
        try await apiClient.get("/trades/\(id)", as: Trade.self)
    }

    func createTrade(_ request: TradeCreateRequest) async throws -> Trade {
        try await apiClient.post("/trades", body: request, as: Trade.self)
    }

    func updateTrade(id: Int, request: TradeUpdateRequest) async throws -> Trade {
        try await apiClient.put("/trades/\(id)", body: request, as: Trade.self)
    }

    func deleteTrade(id: Int) async throws {
        try await apiClient.delete("/trades/\(id)")
    }
}
