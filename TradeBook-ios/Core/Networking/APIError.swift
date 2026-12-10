import Foundation

enum APIError: LocalizedError, Equatable {
    case invalidURL
    case invalidResponse
    case unauthorized(String)
    case serverError(statusCode: Int, message: String)
    case decodingError(String)
    case networkError(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return L10n.tr(.errorInvalidUrl)
        case .invalidResponse:
            return L10n.tr(.errorInvalidResponse)
        case .unauthorized(let message):
            return message
        case .serverError(_, let message):
            return message
        case .decodingError:
            return L10n.tr(.errorDecoding)
        case .networkError(let message):
            return message
        }
    }
}
