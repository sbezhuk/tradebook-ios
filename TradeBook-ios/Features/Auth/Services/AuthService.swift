import Foundation

protocol AuthServiceProtocol: Sendable {
    func getToken() async -> String?
    func setToken(_ token: String?) async
    func getMe() async throws -> User
    func login(usernameOrEmail: String, password: String) async throws -> LoginResult
    func verifyLoginOtp(tempToken: String, otpCode: String) async throws -> AuthResponse
    func sendRegisterOtp(email: String, username: String, password: String) async throws -> OtpSendResponse
    func register(email: String, username: String, password: String, otpCode: String) async throws -> AuthResponse
    func resendOtp(email: String?, tempToken: String?, purpose: OtpPurpose) async throws -> OtpSendResponse
}

final class AuthService: AuthServiceProtocol {
    private let apiClient: APIClient

    init(apiClient: APIClient = APIClient()) {
        self.apiClient = apiClient
    }

    func getToken() async -> String? {
        await apiClient.getToken()
    }

    func setToken(_ token: String?) async {
        await apiClient.setToken(token)
    }

    func getMe() async throws -> User {
        try await apiClient.get("/auth/me", as: User.self)
    }

    func login(usernameOrEmail: String, password: String) async throws -> LoginResult {
        let body = LoginRequest(usernameOrEmail: usernameOrEmail, password: password, otpCode: nil)
        let result = try await apiClient.post("/auth/login", body: body, as: LoginResult.self)
        if case .authenticated(let auth) = result {
            await apiClient.setToken(auth.accessToken)
        }
        return result
    }

    func verifyLoginOtp(tempToken: String, otpCode: String) async throws -> AuthResponse {
        let body = VerifyLoginOtpRequest(tempToken: tempToken, otpCode: otpCode)
        let response = try await apiClient.post("/auth/login/verify-otp", body: body, as: AuthResponse.self)
        await apiClient.setToken(response.accessToken)
        return response
    }

    func sendRegisterOtp(email: String, username: String, password: String) async throws -> OtpSendResponse {
        let body = SendRegisterOtpRequest(email: email, username: username, password: password)
        return try await apiClient.post("/auth/register/send-otp", body: body, as: OtpSendResponse.self)
    }

    func register(email: String, username: String, password: String, otpCode: String) async throws -> AuthResponse {
        let body = RegisterRequest(email: email, username: username, password: password, otpCode: otpCode)
        let response = try await apiClient.post("/auth/register", body: body, as: AuthResponse.self)
        await apiClient.setToken(response.accessToken)
        return response
    }

    func resendOtp(email: String?, tempToken: String?, purpose: OtpPurpose) async throws -> OtpSendResponse {
        let body = ResendOtpRequest(email: email, tempToken: tempToken, purpose: purpose)
        return try await apiClient.post("/auth/resend-otp", body: body, as: OtpSendResponse.self)
    }
}
