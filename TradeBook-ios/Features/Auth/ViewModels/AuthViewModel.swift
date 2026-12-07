import Foundation
import Observation

@Observable
@MainActor
final class AuthViewModel {
    enum Step: Equatable {
        case form
        case otp
    }

    var step: Step = .form
    var isRegister = false

    // Form fields
    var usernameOrEmail = ""
    var username = ""
    var email = ""
    var password = ""

    // OTP state
    var tempToken: String?
    var emailMasked = ""
    var otpDigits: [String] = Array(repeating: "", count: 6)
    var cooldownSeconds = 0
    var isResending = false

    // Feedback
    var errorMessage: String?
    var infoMessage: String?
    var isLoading = false

    private let authStore: AuthStore
    private var cooldownTask: Task<Void, Never>?

    init(authStore: AuthStore) {
        self.authStore = authStore
    }

    var otpCode: String {
        otpDigits.joined()
    }

    var isOtpComplete: Bool {
        otpCode.count == 6
    }

    func switchMode(register: Bool) {
        isRegister = register
        errorMessage = nil
        infoMessage = nil
    }

    func submitForm() async {
        errorMessage = nil
        infoMessage = nil
        isLoading = true
        defer { isLoading = false }

        do {
            if isRegister {
                let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
                let cleanUsername = username.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !cleanEmail.isEmpty, !cleanUsername.isEmpty, !password.isEmpty else {
                    errorMessage = "Будь ласка, заповніть усі поля"
                    return
                }
                guard password.count >= 6 else {
                    errorMessage = "Пароль має містити щонайменше 6 символів"
                    return
                }
                let res = try await authStore.sendRegisterOtp(
                    email: cleanEmail,
                    username: cleanUsername,
                    password: password
                )
                emailMasked = cleanEmail
                resetOtpDigits()
                startCooldown(seconds: res.cooldownSeconds > 0 ? res.cooldownSeconds : 60)
                step = .otp
            } else {
                let cleanLogin = usernameOrEmail.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !cleanLogin.isEmpty, !password.isEmpty else {
                    errorMessage = "Будь ласка, введіть логін або email та пароль"
                    return
                }
                let res = try await authStore.login(usernameOrEmail: cleanLogin, password: password)
                if case .otpRequired(let otpInfo) = res {
                    tempToken = otpInfo.tempToken
                    emailMasked = otpInfo.emailMasked
                    resetOtpDigits()
                    startCooldown(seconds: 60)
                    step = .otp
                }
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func loginDemo() async {
        errorMessage = nil
        infoMessage = nil
        isLoading = true
        defer { isLoading = false }

        do {
            try await authStore.loginDemo()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func submitOtp() async {
        let code = otpCode
        guard code.count == 6 else {
            errorMessage = "Введіть повний 6-значний код підтвердження"
            return
        }

        errorMessage = nil
        infoMessage = nil
        isLoading = true
        defer { isLoading = false }

        do {
            if isRegister {
                let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
                let cleanUsername = username.trimmingCharacters(in: .whitespacesAndNewlines)
                try await authStore.registerWithOtp(
                    email: cleanEmail,
                    username: cleanUsername,
                    password: password,
                    otpCode: code
                )
            } else {
                guard let tempToken else {
                    errorMessage = "Сесія завершилась. Будь ласка, введіть логін знову."
                    return
                }
                try await authStore.verifyLoginOtp(tempToken: tempToken, otpCode: code)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func resendOtp() async {
        guard cooldownSeconds == 0, !isResending else { return }

        errorMessage = nil
        infoMessage = nil
        isResending = true
        defer { isResending = false }

        do {
            let response: OtpSendResponse
            if isRegister {
                let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
                response = try await authStore.resendOtp(email: cleanEmail, tempToken: nil, purpose: .registration)
            } else {
                response = try await authStore.resendOtp(email: nil, tempToken: tempToken, purpose: .login)
            }
            startCooldown(seconds: response.cooldownSeconds > 0 ? response.cooldownSeconds : 60)
            infoMessage = "Новий 6-значний код надіслано на вашу пошту"
            resetOtpDigits()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func backToForm() {
        step = .form
        errorMessage = nil
        infoMessage = nil
        resetOtpDigits()
        cooldownTask?.cancel()
        cooldownSeconds = 0
    }

    func updateOtpDigit(at index: Int, value: String) -> Int? {
        let digitsOnly = value.filter(\.isNumber)
        if digitsOnly.count > 1 {
            applyPastedOtp(digitsOnly)
            return min(digitsOnly.count, 5)
        }

        if digitsOnly.isEmpty {
            otpDigits[index] = ""
            return nil
        }

        otpDigits[index] = String(digitsOnly.suffix(1))
        return index < 5 ? index + 1 : index
    }

    func applyPastedOtp(_ text: String) {
        let clean = Array(text.filter(\.isNumber).prefix(6))
        guard !clean.isEmpty else { return }
        for idx in 0..<6 {
            otpDigits[idx] = idx < clean.count ? String(clean[idx]) : ""
        }
    }

    private func resetOtpDigits() {
        otpDigits = Array(repeating: "", count: 6)
    }

    private func startCooldown(seconds: Int) {
        cooldownTask?.cancel()
        cooldownSeconds = seconds
        cooldownTask = Task { [weak self] in
            while let self, self.cooldownSeconds > 0, !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                if Task.isCancelled { break }
                if self.cooldownSeconds > 0 {
                    self.cooldownSeconds -= 1
                }
            }
        }
    }
}
