import SwiftUI

struct AuthFormView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Bindable var viewModel: AuthViewModel

    private enum Field: Hashable {
        case email
        case username
        case password
    }

    @FocusState private var focusedField: Field?

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)

        VStack(spacing: 18) {
            // Quick Demo Button
            Button {
                focusedField = nil
                Task {
                    await viewModel.loginDemo()
                }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "sparkles")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.accent)
                        .frame(width: 36, height: 36)
                        .background(palette.accentSoftBackground, in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Демо-режим в 1 клік")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(palette.primaryText)
                        Text("Готові угоди для швидкого ознайомлення")
                            .font(.caption2)
                            .foregroundStyle(palette.mutedText)
                    }

                    Spacer()

                    Image(systemName: "arrow.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.mutedText)
                }
                .padding(14)
                .background(palette.glassSurfaceSubtle, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(palette.accentSoftBorder, lineWidth: 1)
                }
            }
            .buttonStyle(.plain)
            .disabled(viewModel.isLoading)

            // Divider
            HStack(spacing: 10) {
                Rectangle()
                    .fill(palette.divider)
                    .frame(height: 1)
                Text("АБО ВЛАСНИЙ АКАУНТ")
                    .font(.caption2.weight(.medium))
                    .tracking(0.8)
                    .foregroundStyle(palette.mutedText)
                    .fixedSize()
                Rectangle()
                    .fill(palette.divider)
                    .frame(height: 1)
            }

            // Login / Register Tabs
            HStack(spacing: 0) {
                tabButton(title: "Вхід", isSelected: !viewModel.isRegister, palette: palette) {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        viewModel.switchMode(register: false)
                    }
                }
                tabButton(title: "Реєстрація", isSelected: viewModel.isRegister, palette: palette) {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        viewModel.switchMode(register: true)
                    }
                }
            }
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(palette.divider)
                    .frame(height: 1)
            }

            if let error = viewModel.errorMessage {
                StatusBanner(kind: .error, message: error)
            }

            // Form Inputs
            VStack(spacing: 14) {
                if viewModel.isRegister {
                    GlassTextField(
                        label: "Email для перевірки OTP",
                        placeholder: "alex@gmail.com",
                        systemImage: "envelope",
                        text: $viewModel.email,
                        keyboardType: .emailAddress,
                        textContentType: .emailAddress,
                        isFocused: focusedField == .email
                    )
                    .focused($focusedField, equals: .email)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .username }
                }

                GlassTextField(
                    label: viewModel.isRegister ? "Ім'я користувача" : "Логін або Email",
                    placeholder: viewModel.isRegister ? "trader_pro" : "trader або email",
                    systemImage: "person",
                    text: viewModel.isRegister ? $viewModel.username : $viewModel.usernameOrEmail,
                    keyboardType: viewModel.isRegister ? .default : .emailAddress,
                    textContentType: .username,
                    isFocused: focusedField == .username
                )
                .focused($focusedField, equals: .username)
                .submitLabel(.next)
                .onSubmit { focusedField = .password }

                GlassTextField(
                    label: "Пароль",
                    placeholder: "••••••••",
                    systemImage: "lock",
                    text: $viewModel.password,
                    isSecure: true,
                    textContentType: viewModel.isRegister ? .newPassword : .password,
                    isFocused: focusedField == .password
                )
                .focused($focusedField, equals: .password)
                .submitLabel(.go)
                .onSubmit {
                    Task {
                        await viewModel.submitForm()
                    }
                }
            }

            // Primary Submit CTA
            Button {
                focusedField = nil
                Task {
                    await viewModel.submitForm()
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
                            ? "Зачекайте..."
                            : (viewModel.isRegister ? "Отримати код на Email" : "Увійти")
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
            .disabled(viewModel.isLoading)
            .opacity(viewModel.isLoading ? 0.6 : 1)
        }
    }

    private func tabButton(
        title: String,
        isSelected: Bool,
        palette: TradeBookTheme.Palette,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            VStack(spacing: 10) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isSelected ? palette.primaryText : palette.mutedText)
                Rectangle()
                    .fill(isSelected ? palette.accent : .clear)
                    .frame(height: 2)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
}
