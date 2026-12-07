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
            return "Некоректна адреса сервера"
        case .invalidResponse:
            return "Некоректна відповідь сервера"
        case .unauthorized(let message):
            return message
        case .serverError(_, let message):
            return message
        case .decodingError:
            return "Не вдалося обробити відповідь сервера"
        case .networkError(let message):
            return message
        }
    }
}
