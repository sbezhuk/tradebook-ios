import Foundation
import Observation

@Observable
@MainActor
final class TradesStore {
    private(set) var trades: [Trade] = []
    private(set) var total = 0
    private(set) var isLoading = false
    private(set) var isLoadingMore = false
    var errorMessage: String?

    var filters = TradeFilters()

    private let tradeService: TradeServiceProtocol
    private let pageSize = 30

    init(tradeService: TradeServiceProtocol = TradeService()) {
        self.tradeService = tradeService
    }

    var hasMore: Bool {
        trades.count < total
    }

    func loadTrades(accountId: Int?) async {
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        do {
            let response = try await tradeService.getTrades(
                accountId: accountId,
                filters: filters,
                skip: 0,
                limit: pageSize
            )
            trades = response.items
            total = response.total
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loadMore(accountId: Int?) async {
        guard hasMore, !isLoading, !isLoadingMore else { return }
        isLoadingMore = true
        defer { isLoadingMore = false }

        do {
            let response = try await tradeService.getTrades(
                accountId: accountId,
                filters: filters,
                skip: trades.count,
                limit: pageSize
            )
            let existingIds = Set(trades.map(\.id))
            let newItems = response.items.filter { !existingIds.contains($0.id) }
            trades.append(contentsOf: newItems)
            total = response.total
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func createTrade(_ request: TradeCreateRequest) async throws -> Trade {
        let created = try await tradeService.createTrade(request)
        return created
    }

    func updateTrade(id: Int, request: TradeUpdateRequest) async throws -> Trade {
        let updated = try await tradeService.updateTrade(id: id, request: request)
        if let idx = trades.firstIndex(where: { $0.id == id }) {
            trades[idx] = updated
        }
        return updated
    }

    func deleteTrade(id: Int) async throws {
        try await tradeService.deleteTrade(id: id)
        trades.removeAll { $0.id == id }
        total = max(0, total - 1)
    }

    func resetFilters() {
        filters = TradeFilters()
    }

    func reset() {
        trades = []
        total = 0
        errorMessage = nil
        filters = TradeFilters()
    }
}
