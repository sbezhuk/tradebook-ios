import Foundation

extension Notification.Name {
    static let tradeBookUnauthorized = Notification.Name("tradebook.auth.unauthorized")
}

actor APIClient {
    private let session: URLSession
    private let tokenStorage: TokenStorage
    private let decoder: JSONDecoder
    private let encoder: JSONEncoder

    private var cachedToken: String?

    init(
        session: URLSession = .shared,
        tokenStorage: TokenStorage = KeychainService()
    ) {
        self.session = session
        self.tokenStorage = tokenStorage
        self.cachedToken = tokenStorage.loadToken()

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        self.decoder = decoder

        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        self.encoder = encoder
    }

    func getToken() -> String? {
        if let cachedToken {
            return cachedToken
        }
        let loaded = tokenStorage.loadToken()
        cachedToken = loaded
        return loaded
    }

    func setToken(_ token: String?) {
        cachedToken = token
        if let token {
            tokenStorage.saveToken(token)
        } else {
            tokenStorage.deleteToken()
        }
    }

    func get<Response: Decodable>(
        _ path: String,
        as responseType: Response.Type = Response.self
    ) async throws -> Response {
        try await request(path: path, method: "GET", body: Optional<EmptyBody>.none, as: responseType)
    }

    func post<Body: Encodable, Response: Decodable>(
        _ path: String,
        body: Body,
        as responseType: Response.Type = Response.self
    ) async throws -> Response {
        try await request(path: path, method: "POST", body: body, as: responseType)
    }

    func put<Body: Encodable, Response: Decodable>(
        _ path: String,
        body: Body,
        as responseType: Response.Type = Response.self
    ) async throws -> Response {
        try await request(path: path, method: "PUT", body: body, as: responseType)
    }

    func delete(_ path: String) async throws {
        _ = try await request(path: path, method: "DELETE", body: Optional<EmptyBody>.none, as: EmptyResponse.self)
    }

    func delete<Response: Decodable>(
        _ path: String,
        as responseType: Response.Type = Response.self
    ) async throws -> Response {
        try await request(path: path, method: "DELETE", body: Optional<EmptyBody>.none, as: responseType)
    }

    private func request<Body: Encodable, Response: Decodable>(
        path: String,
        method: String,
        body: Body?,
        as responseType: Response.Type
    ) async throws -> Response {
        let baseString = await APIConfig.baseURL.absoluteString.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let normalizedPath = path.hasPrefix("/") ? path : "/\(path)"
        guard let url = URL(string: baseString + normalizedPath) else {
            throw APIError.invalidURL
        }

        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = method
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue("application/json", forHTTPHeaderField: "Accept")

        let hadToken = getToken() != nil
        if let token = getToken() {
            urlRequest.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }

        if let body {
            urlRequest.httpBody = try encoder.encode(body)
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: urlRequest)
        } catch {
            if error.isCancellationError || Task.isCancelled {
                throw CancellationError()
            }
            throw APIError.networkError(L10n.tr(.errorNetwork))
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        if httpResponse.statusCode == 401 {
            let payload = parseErrorPayload(from: data)
            if hadToken {
                setToken(nil)
                await MainActor.run {
                    NotificationCenter.default.post(name: .tradeBookUnauthorized, object: nil)
                }
                throw APIError.unauthorized(
                    code: payload?.code,
                    params: payload?.params ?? [:],
                    message: payload?.fallbackMessage ?? L10n.tr(.errorSessionExpired)
                )
            } else {
                throw APIError.unauthorized(
                    code: payload?.code,
                    params: payload?.params ?? [:],
                    message: payload?.fallbackMessage ?? L10n.tr(.errorInvalidCredentials)
                )
            }
        }

        guard (200..<300).contains(httpResponse.statusCode) else {
            let payload = parseErrorPayload(from: data)
            let message = payload?.fallbackMessage ?? L10n.tr(.errorRequestStatus, httpResponse.statusCode)
            throw APIError.serverError(
                statusCode: httpResponse.statusCode,
                code: payload?.code,
                params: payload?.params ?? [:],
                message: message
            )
        }

        if httpResponse.statusCode == 204 || data.isEmpty, Response.self == EmptyResponse.self {
            return EmptyResponse() as! Response
        }

        do {
            return try decoder.decode(Response.self, from: data)
        } catch {
            throw APIError.decodingError(error.localizedDescription)
        }
    }

    private func parseErrorPayload(from data: Data) -> BackendErrorPayload? {
        guard !data.isEmpty,
              let payload = try? JSONDecoder().decode(BackendErrorPayload.self, from: data) else {
            return nil
        }
        return payload
    }
}

private struct EmptyBody: Encodable {}
private struct EmptyResponse: Decodable {}
