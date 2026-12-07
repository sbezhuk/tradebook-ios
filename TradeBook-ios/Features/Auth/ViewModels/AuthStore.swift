import Foundation
import Observation

@Observable
@MainActor
final class AuthStore {
    private(set) var currentUser: User?
    private(set) var isCheckingSession = true

    var isAuthenticated: Bool {
        currentUser != nil
    }

    private let authService: AuthServiceProtocol
    private var unauthorizedObserver: NSObjectProtocol?

    init(authService: AuthServiceProtocol = AuthService()) {
        self.authService = authService
        self.unauthorizedObserver = NotificationCenter.default.addObserver(
            forName: .tradeBookUnauthorized,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.currentUser = nil
            }
        }
    }

    func restoreSession() async {
        isCheckingSession = true
        defer { isCheckingSession = false }

        guard await authService.getToken() != nil else {
            currentUser = nil
            return
        }

        do {
            currentUser = try await authService.getMe()
        } catch {
            await authService.setToken(nil)
            currentUser = nil
        }
    }

    func login(usernameOrEmail: String, password: String) async throws -> LoginResult {
        let result = try await authService.login(usernameOrEmail: usernameOrEmail, password: password)
        if case .authenticated(let auth) = result {
            currentUser = auth.user
        }
        return result
    }

    func verifyLoginOtp(tempToken: String, otpCode: String) async throws {
        let response = try await authService.verifyLoginOtp(tempToken: tempToken, otpCode: otpCode)
        currentUser = response.user
    }

    func sendRegisterOtp(email: String, username: String, password: String) async throws -> OtpSendResponse {
        try await authService.sendRegisterOtp(email: email, username: username, password: password)
    }

    func registerWithOtp(email: String, username: String, password: String, otpCode: String) async throws {
        let response = try await authService.register(
            email: email,
            username: username,
            password: password,
            otpCode: otpCode
        )
        currentUser = response.user
    }

    func resendOtp(email: String?, tempToken: String?, purpose: OtpPurpose) async throws -> OtpSendResponse {
        try await authService.resendOtp(email: email, tempToken: tempToken, purpose: purpose)
    }

    func loginDemo() async throws {
        _ = try await login(usernameOrEmail: "trader", password: "password123")
    }

    func logout() {
        currentUser = nil
        Task {
            await authService.setToken(nil)
        }
    }
}
