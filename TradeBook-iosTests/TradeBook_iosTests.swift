import Foundation
import Testing
@testable import TradeBook_ios

struct TradeBook_iosTests {
    @Test func decodesDirectAuthLoginResult() throws {
        let json = """
        {
          "access_token": "jwt.token.value",
          "token_type": "bearer",
          "user": {
            "id": 1,
            "email": "trader@tradebook.app",
            "username": "trader",
            "created_at": "2026-01-01T00:00:00Z"
          }
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let result = try decoder.decode(LoginResult.self, from: json)

        guard case .authenticated(let auth) = result else {
            Issue.record("Expected authenticated result")
            return
        }
        #expect(auth.accessToken == "jwt.token.value")
        #expect(auth.user.username == "trader")
    }

    @Test func decodesOtpRequiredLoginResult() throws {
        let json = """
        {
          "otp_required": true,
          "temp_token": "temp.jwt.token",
          "email_masked": "t***@gmail.com",
          "message": "Код підтвердження надіслано на вашу пошту"
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let result = try decoder.decode(LoginResult.self, from: json)

        guard case .otpRequired(let otp) = result else {
            Issue.record("Expected otpRequired result")
            return
        }
        #expect(otp.otpRequired == true)
        #expect(otp.tempToken == "temp.jwt.token")
        #expect(otp.emailMasked == "t***@gmail.com")
    }

    @MainActor
    @Test func viewModelValidatesRegistrationPasswordLength() async {
        let store = AuthStore(authService: MockAuthService())
        let viewModel = AuthViewModel(authStore: store)
        viewModel.switchMode(register: true)
        viewModel.email = "alex@gmail.com"
        viewModel.username = "alex"
        viewModel.password = "123"

        await viewModel.submitForm()

        #expect(viewModel.step == .form)
        #expect(viewModel.errorMessage == "Пароль має містити щонайменше 6 символів")
    }

    @MainActor
    @Test func viewModelTransitionsToOtpOnLoginAndVerifies() async {
        let mock = MockAuthService()
        let store = AuthStore(authService: mock)
        let viewModel = AuthViewModel(authStore: store)

        viewModel.usernameOrEmail = "alex"
        viewModel.password = "secret123"
        await viewModel.submitForm()

        #expect(viewModel.step == .otp)
        #expect(viewModel.tempToken == "temp-123")
        #expect(viewModel.emailMasked == "a***@gmail.com")

        viewModel.applyPastedOtp("123456")
        #expect(viewModel.otpCode == "123456")

        await viewModel.submitOtp()
        #expect(store.isAuthenticated == true)
        #expect(store.currentUser?.username == "alex")
    }

    @MainActor
    @Test func demoLoginAuthenticatesImmediately() async {
        let mock = MockAuthService()
        let store = AuthStore(authService: mock)
        let viewModel = AuthViewModel(authStore: store)

        await viewModel.loginDemo()

        #expect(store.isAuthenticated == true)
        #expect(store.currentUser?.username == "trader")
    }

    @Test func decodesAccountListResponse() throws {
        let json = """
        {
          "items": [
            {
              "id": 10,
              "user_id": 1,
              "name": "Hyperliquid Main",
              "platform": "HYPERLIQUID",
              "account_type": "FUTURES",
              "currency": "USD",
              "color": "#c49bff",
              "is_default": true,
              "created_at": "2026-01-01T00:00:00Z",
              "trades_count": 12,
              "open_trades": 2,
              "total_pnl": 450.5,
              "trade_pnl": 460.0,
              "funding_pnl": -9.5,
              "total_deposits": 1000.0,
              "current_balance": 1450.5
            }
          ],
          "total": 1
        }
        """.data(using: .utf8)!

        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let response = try decoder.decode(AccountListResponse.self, from: json)

        #expect(response.total == 1)
        #expect(response.items.first?.name == "Hyperliquid Main")
        #expect(response.items.first?.currentBalance == 1450.5)
        #expect(response.items.first?.platformDisplay == "Hyperliquid")
    }

    @MainActor
    @Test func accountsStoreAggregatesAndSwitchesAccounts() async {
        let mock = MockAccountService()
        let store = AccountsStore(accountService: mock)
        store.selectAccount(nil)

        await store.loadAccounts()

        #expect(store.accounts.count == 2)
        #expect(store.displayedBalance == 2500.0)
        #expect(store.displayedPnl == 300.0)
        #expect(store.displayedOpenTradesCount == 3)

        store.selectAccount(2)
        #expect(store.activeAccount?.name == "OKX Spot")
        #expect(store.displayedBalance == 1000.0)
        #expect(store.displayedOpenTradesCount == 1)
    }
}

@MainActor
private final class MockAccountService: AccountServiceProtocol {
    func getAccounts() async throws -> AccountListResponse {
        AccountListResponse(
            items: [
                TradingAccount(
                    id: 1, userId: 1, name: "HL Main", platform: "HYPERLIQUID",
                    accountType: "FUTURES", currency: "USD", color: "#c49bff",
                    isDefault: true, createdAt: "2026-01-01T00:00:00Z",
                    tradesCount: 10, openTrades: 2, totalPnl: 250.0,
                    tradePnl: 250.0, fundingPnl: 0, totalDeposits: 1250.0, currentBalance: 1500.0
                ),
                TradingAccount(
                    id: 2, userId: 1, name: "OKX Spot", platform: "OKX",
                    accountType: "SPOT", currency: "USD", color: "#60a5fa",
                    isDefault: false, createdAt: "2026-01-02T00:00:00Z",
                    tradesCount: 5, openTrades: 1, totalPnl: 50.0,
                    tradePnl: 50.0, fundingPnl: 0, totalDeposits: 950.0, currentBalance: 1000.0
                ),
            ],
            total: 2
        )
    }

    func createAccount(_ request: AccountCreateRequest) async throws -> TradingAccount {
        TradingAccount(
            id: 3, userId: 1, name: request.name, platform: request.platform,
            accountType: request.accountType, currency: request.currency, color: request.color,
            isDefault: request.isDefault, createdAt: "2026-01-03T00:00:00Z",
            tradesCount: 0, openTrades: 0, totalPnl: 0,
            tradePnl: 0, fundingPnl: 0, totalDeposits: 0, currentBalance: 0
        )
    }

    func updateAccount(id: Int, request: AccountUpdateRequest) async throws -> TradingAccount {
        fatalError("Unused")
    }

    func deleteAccount(id: Int, deleteData: Bool) async throws {}

    func clearAccountTrades(accountId: Int) async throws -> DeleteTradesResponse {
        DeleteTradesResponse(deletedCount: 0)
    }
}

@MainActor
private final class MockAuthService: AuthServiceProtocol {
    private var token: String?

    func getToken() async -> String? {
        token
    }

    func setToken(_ token: String?) async {
        self.token = token
    }

    func getMe() async throws -> User {
        User(id: 1, email: "alex@gmail.com", username: "alex", createdAt: "2026-01-01T00:00:00Z")
    }

    func login(usernameOrEmail: String, password: String) async throws -> LoginResult {
        if usernameOrEmail == "trader" {
            let user = User(id: 1, email: "demo@tradebook.app", username: "trader", createdAt: "2026-01-01T00:00:00Z")
            let auth = AuthResponse(accessToken: "demo-token", tokenType: "bearer", user: user)
            token = auth.accessToken
            return .authenticated(auth)
        }
        return .otpRequired(
            LoginOtpRequiredResponse(
                otpRequired: true,
                tempToken: "temp-123",
                emailMasked: "a***@gmail.com",
                message: "Код надіслано"
            )
        )
    }

    func verifyLoginOtp(tempToken: String, otpCode: String) async throws -> AuthResponse {
        let user = User(id: 2, email: "alex@gmail.com", username: "alex", createdAt: "2026-01-01T00:00:00Z")
        let auth = AuthResponse(accessToken: "verified-token", tokenType: "bearer", user: user)
        token = auth.accessToken
        return auth
    }

    func sendRegisterOtp(email: String, username: String, password: String) async throws -> OtpSendResponse {
        OtpSendResponse(message: "Sent", email: email, expiresInSeconds: 600, cooldownSeconds: 60)
    }

    func register(email: String, username: String, password: String, otpCode: String) async throws -> AuthResponse {
        let user = User(id: 3, email: email, username: username, createdAt: "2026-01-01T00:00:00Z")
        let auth = AuthResponse(accessToken: "reg-token", tokenType: "bearer", user: user)
        token = auth.accessToken
        return auth
    }

    func resendOtp(email: String?, tempToken: String?, purpose: OtpPurpose) async throws -> OtpSendResponse {
        OtpSendResponse(message: "Resent", email: email ?? "a***@gmail.com", expiresInSeconds: 600, cooldownSeconds: 60)
    }
}
