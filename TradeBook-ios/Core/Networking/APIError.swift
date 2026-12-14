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

extension Error {
    var isCancellationError: Bool {
        if self is CancellationError {
            return true
        }
        if let urlError = self as? URLError, urlError.code == .cancelled {
            return true
        }
        let nsError = self as NSError
        return nsError.domain == NSURLErrorDomain && nsError.code == NSURLErrorCancelled
    }
}
