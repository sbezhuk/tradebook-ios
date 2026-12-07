import Foundation

struct User: Codable, Identifiable, Equatable, Sendable {
    let id: Int
    let email: String
    let username: String
    let createdAt: String
}

struct AuthResponse: Codable, Equatable, Sendable {
    let accessToken: String
    let tokenType: String
    let user: User
}

struct LoginOtpRequiredResponse: Codable, Equatable, Sendable {
    let otpRequired: Bool
    let tempToken: String
    let emailMasked: String
    let message: String
}

enum LoginResult: Decodable, Equatable, Sendable {
    case authenticated(AuthResponse)
    case otpRequired(LoginOtpRequiredResponse)

    private enum CodingKeys: String, CodingKey {
        case accessToken
        case otpRequired
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let otpRequired = try container.decodeIfPresent(Bool.self, forKey: .otpRequired), otpRequired {
            let response = try LoginOtpRequiredResponse(from: decoder)
            self = .otpRequired(response)
        } else {
            let response = try AuthResponse(from: decoder)
            self = .authenticated(response)
        }
    }
}

struct OtpSendResponse: Codable, Equatable, Sendable {
    let message: String
    let email: String
    let expiresInSeconds: Int
    let cooldownSeconds: Int
}

enum OtpPurpose: String, Codable, Sendable {
    case registration
    case login
}

// MARK: - Requests

struct SendRegisterOtpRequest: Encodable, Sendable {
    let email: String
    let username: String
    let password: String
}

struct RegisterRequest: Encodable, Sendable {
    let email: String
    let username: String
    let password: String
    let otpCode: String?
}

struct LoginRequest: Encodable, Sendable {
    let usernameOrEmail: String
    let password: String
    let otpCode: String?
}

struct VerifyLoginOtpRequest: Encodable, Sendable {
    let tempToken: String
    let otpCode: String
}

struct ResendOtpRequest: Encodable, Sendable {
    let email: String?
    let tempToken: String?
    let purpose: OtpPurpose
}
