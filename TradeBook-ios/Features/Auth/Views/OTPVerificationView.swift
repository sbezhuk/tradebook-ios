import SwiftUI

struct OTPVerificationView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Bindable var viewModel: AuthViewModel

    @FocusState private var focusedIndex: Int?

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)

        VStack(spacing: 18) {
            // Back Button
            HStack {
                Button {
                    viewModel.backToForm()
                } label: {
                    Label(
                        viewModel.isRegister ? "Змінити дані реєстрації" : "Назад до форми входу",
                        systemImage: "arrow.left"
                    )
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.secondaryText)
                }
                .buttonStyle(.plain)
                Spacer()
            }

            // Header
            VStack(spacing: 10) {
                Image(systemName: "key.fill")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(palette.accent)
                    .frame(width: 50, height: 50)
                    .background(palette.accentSoftBackground, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(palette.accentSoftBorder, lineWidth: 1)
                    }

                Text(viewModel.isRegister ? "Підтвердження реєстрації" : "Введіть код підтвердження")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(palette.primaryText)

                Text("6-значний код відправлено на вашу електронну адресу")
                    .font(.caption)
                    .foregroundStyle(palette.secondaryText)
                    .multilineTextAlignment(.center)

                HStack(spacing: 6) {
                    Image(systemName: "envelope")
                        .font(.caption2)
                        .foregroundStyle(palette.accent)
                    Text(viewModel.emailMasked)
                        .font(.caption.monospaced())
                        .foregroundStyle(palette.primaryText)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(palette.glassSurfaceSubtle, in: Capsule())
                .overlay {
                    Capsule()
                        .strokeBorder(palette.glassBorder, lineWidth: 1)
                }
            }

            if let error = viewModel.errorMessage {
                StatusBanner(kind: .error, message: error)
            }

            if let info = viewModel.infoMessage {
                StatusBanner(kind: .success, message: info)
            }

            // 6 Digit OTP Boxes
            HStack(spacing: 8) {
                ForEach(0..<6, id: \.self) { index in
                    TextField("", text: $viewModel.otpDigits[index])
                        .keyboardType(.numberPad)
                        .textContentType(.oneTimeCode)
                        .multilineTextAlignment(.center)
                        .font(.title2.weight(.bold).monospacedDigit())
                        .foregroundStyle(palette.primaryText)
                        .frame(height: 54)
                        .frame(maxWidth: .infinity)
                        .background {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .fill(palette.inputBackground)
                        }
                        .overlay {
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(
                                    focusedIndex == index ? palette.inputFocusedBorder : palette.inputBorder,
                                    lineWidth: focusedIndex == index ? 1.5 : 1
                                )
                        }
                        .focused($focusedIndex, equals: index)
                        .onChange(of: viewModel.otpDigits[index]) { _, newValue in
                            let nextFocus = viewModel.updateOtpDigit(at: index, value: newValue)
                            if let nextFocus {
                                focusedIndex = nextFocus
                            }
                        }
                }
            }
            .onAppear {
                focusedIndex = 0
            }

            // Resend OTP
            Group {
                if viewModel.cooldownSeconds > 0 {
                    HStack(spacing: 4) {
                        Text("Надіслати код повторно через")
                            .foregroundStyle(palette.mutedText)
                        Text("\(viewModel.cooldownSeconds) с")
                            .fontWeight(.semibold)
                            .monospacedDigit()
                            .foregroundStyle(palette.secondaryText)
                    }
                    .font(.caption)
                } else {
                    Button {
                        Task {
                            await viewModel.resendOtp()
                            focusedIndex = 0
                        }
                    } label: {
                        HStack(spacing: 6) {
                            if viewModel.isResending {
                                ProgressView()
                                    .controlSize(.mini)
                            } else {
                                Image(systemName: "arrow.clockwise")
                            }
                            Text(viewModel.isResending ? "Відправка..." : "Надіслати код повторно")
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.accent)
                    }
                    .buttonStyle(.plain)
                    .disabled(viewModel.isResending)
                }
            }

            // Verify Button
            Button {
                focusedIndex = nil
                Task {
                    await viewModel.submitOtp()
                }
            } label: {
                HStack(spacing: 8) {
                    if viewModel.isLoading {
                        ProgressView()
                            .tint(palette.accentText)
                            .controlSize(.small)
                    }
                    Text(
                        viewModel.isLoading
                            ? "Перевірка..."
                            : (viewModel.isRegister ? "Завершити реєстрацію" : "Підтвердити та увійти")
                    )
                    .font(.subheadline.weight(.bold))
                }
                .foregroundStyle(palette.accentText)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(palette.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .shadow(color: palette.accent.opacity(0.35), radius: 14, x: 0, y: 6)
            }
            .buttonStyle(.plain)
            .disabled(viewModel.isLoading || !viewModel.isOtpComplete)
            .opacity(viewModel.isLoading || !viewModel.isOtpComplete ? 0.45 : 1)

            HStack(spacing: 6) {
                Image(systemName: "checkmark.shield.fill")
                    .foregroundStyle(palette.accent)
                Text("Захист через Gmail SMTP & OTP")
                    .foregroundStyle(palette.mutedText)
            }
            .font(.caption2)
        }
    }
}
