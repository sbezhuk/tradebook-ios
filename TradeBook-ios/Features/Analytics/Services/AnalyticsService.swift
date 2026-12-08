import Foundation

protocol AnalyticsServiceProtocol: Sendable {
    func getAnalytics(month: String?, accountId: Int?) async throws -> AnalyticsResponse
}

final class AnalyticsService: AnalyticsServiceProtocol {
    private let apiClient: APIClient

    init(apiClient: APIClient = APIClient()) {
        self.apiClient = apiClient
    }

    func getAnalytics(month: String?, accountId: Int?) async throws -> AnalyticsResponse {
        var components = URLComponents()
        var items: [URLQueryItem] = []

        if let month, !month.isEmpty {
            items.append(URLQueryItem(name: "month", value: month))
        }
        if let accountId {
            items.append(URLQueryItem(name: "account_id", value: String(accountId)))
        }

        if !items.isEmpty {
            components.queryItems = items
        }
        let query = components.percentEncodedQuery.map { "?\($0)" } ?? ""
        return try await apiClient.get("/analytics\(query)", as: AnalyticsResponse.self)
    }
}
