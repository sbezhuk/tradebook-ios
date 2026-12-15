import Foundation

enum ErrorParamValue: Decodable, Equatable, Sendable {
    case string(String)
    case int(Int)
    case double(Double)
    case bool(Bool)
    case null

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if container.decodeNil() {
            self = .null
        } else if let boolValue = try? container.decode(Bool.self) {
            self = .bool(boolValue)
        } else if let intValue = try? container.decode(Int.self) {
            self = .int(intValue)
        } else if let doubleValue = try? container.decode(Double.self) {
            self = .double(doubleValue)
        } else if let stringValue = try? container.decode(String.self) {
            self = .string(stringValue)
        } else {
            self = .null
        }
    }

    var stringValue: String {
        switch self {
        case .string(let value):
            return value
        case .int(let value):
            return String(value)
        case .double(let value):
            return String(value)
        case .bool(let value):
            return String(value)
        case .null:
            return ""
        }
    }

    var intValue: Int? {
        switch self {
        case .int(let value):
            return value
        case .double(let value):
            return Int(value)
        case .string(let value):
            return Int(value)
        case .bool, .null:
            return nil
        }
    }
}

enum BackendErrorCode: String, CaseIterable, Sendable {
    // Auth & OTP
    case authInvalidCredentials = "AUTH_INVALID_CREDENTIALS"
    case authUnauthorized = "AUTH_UNAUTHORIZED"
    case authUserNotFound = "AUTH_USER_NOT_FOUND"
    case authEmailExists = "AUTH_EMAIL_EXISTS"
    case authUsernameExists = "AUTH_USERNAME_EXISTS"
    case authEmailOrTempTokenRequired = "AUTH_EMAIL_OR_TEMP_TOKEN_REQUIRED"
    case authInvalidTempToken = "AUTH_INVALID_TEMP_TOKEN"
    case otpRateLimited = "OTP_RATE_LIMITED"
    case otpSendFailed = "OTP_SEND_FAILED"
    case otpRequired = "OTP_REQUIRED"
    case otpNotFoundOrExpired = "OTP_NOT_FOUND_OR_EXPIRED"
    case otpExpired = "OTP_EXPIRED"
    case otpMaxAttempts = "OTP_MAX_ATTEMPTS"
    case otpInvalid = "OTP_INVALID"

    // Accounts
    case accountNameEmpty = "ACCOUNT_NAME_EMPTY"
    case accountNotFound = "ACCOUNT_NOT_FOUND"
    case accountDeleteLastForbidden = "ACCOUNT_DELETE_LAST_FORBIDDEN"

    // Trades & Analytics
    case tradeNotFound = "TRADE_NOT_FOUND"
    case tradeInvalidStatus = "TRADE_INVALID_STATUS"
    case tradeExitPriceRequired = "TRADE_EXIT_PRICE_REQUIRED"
    case invalidMonthFormat = "INVALID_MONTH_FORMAT"
    case invalidDateFormat = "INVALID_DATE_FORMAT"

    // Deposits
    case depositNotFound = "DEPOSIT_NOT_FOUND"

    // CSV Import
    case importCsvFileRequired = "IMPORT_CSV_FILE_REQUIRED"
    case importDepositsCsvFileRequired = "IMPORT_DEPOSITS_CSV_FILE_REQUIRED"
    case importCsvEncodingUtf8 = "IMPORT_CSV_ENCODING_UTF8"
    case importCsvEmpty = "IMPORT_CSV_EMPTY"
    case importCsvMissingColumns = "IMPORT_CSV_MISSING_COLUMNS"
    case importDepositsCsvMissingColumns = "IMPORT_DEPOSITS_CSV_MISSING_COLUMNS"
    case importCsvInvalidTimezone = "IMPORT_CSV_INVALID_TIMEZONE"
    case importCsvParseError = "IMPORT_CSV_PARSE_ERROR"

    // Upload
    case uploadInvalidImageFormat = "UPLOAD_INVALID_IMAGE_FORMAT"
    case uploadSaveFailed = "UPLOAD_SAVE_FAILED"
}

private struct ValidationErrorItem: Decodable {
    let msg: String?
}

struct BackendErrorPayload: Decodable, Equatable, Sendable {
    let detail: String?
    let code: String?
    let params: [String: ErrorParamValue]
    let message: String?

    var fallbackMessage: String? {
        if let detail, !detail.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return detail
        }
        if let message, !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return message
        }
        return nil
    }

    private enum CodingKeys: String, CodingKey {
        case detail
        case code
        case params
        case message
    }

    init(
        detail: String? = nil,
        code: String? = nil,
        params: [String: ErrorParamValue] = [:],
        message: String? = nil
    ) {
        self.detail = detail
        self.code = code
        self.params = params
        self.message = message
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let detailString = try? container.decodeIfPresent(String.self, forKey: .detail) {
            self.detail = detailString
        } else if let validationItems = try? container.decodeIfPresent([ValidationErrorItem].self, forKey: .detail) {
            self.detail = validationItems.first?.msg
        } else {
            self.detail = nil
        }
        self.code = try? container.decodeIfPresent(String.self, forKey: .code)
        self.params = (try? container.decodeIfPresent([String: ErrorParamValue].self, forKey: .params)) ?? [:]
        self.message = try? container.decodeIfPresent(String.self, forKey: .message)
    }
}

enum APIError: LocalizedError, Equatable {
    case invalidURL
    case invalidResponse
    case unauthorized(code: String? = nil, params: [String: ErrorParamValue] = [:], message: String)
    case serverError(statusCode: Int, code: String? = nil, params: [String: ErrorParamValue] = [:], message: String)
    case decodingError(String)
    case networkError(String)

    var errorCode: String? {
        switch self {
        case .unauthorized(let code, _, _),
             .serverError(_, let code, _, _):
            return code
        case .invalidURL, .invalidResponse, .decodingError, .networkError:
            return nil
        }
    }

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return L10n.tr(.errorInvalidUrl)
        case .invalidResponse:
            return L10n.tr(.errorInvalidResponse)
        case .unauthorized(let code, let params, let message):
            return L10n.localizedError(code: code, params: params, fallback: message)
        case .serverError(_, let code, let params, let message):
            return L10n.localizedError(code: code, params: params, fallback: message)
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
