import SwiftUI

struct AuthFormView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(LanguageManager.self) private var languageManager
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
            // Login / Register Tabs
            HStack(spacing: 0) {
                tabButton(title: languageManager.tr(.authTabLogin), isSelected: !viewModel.isRegister, palette: palette) {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        viewModel.switchMode(register: false)
                    }
                }
                tabButton(title: languageManager.tr(.authTabRegister), isSelected: viewModel.isRegister, palette: palette) {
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
                        label: languageManager.tr(.authFieldOtpEmail),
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
                    label: viewModel.isRegister ? languageManager.tr(.authFieldUsername) : languageManager.tr(.authFieldLoginOrEmail),
                    placeholder: viewModel.isRegister ? "trader_pro" : languageManager.tr(.authFieldLoginPlaceholder),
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
                    label: languageManager.tr(.authFieldPassword),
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
                            ? languageManager.tr(.authButtonWait)
                            : (viewModel.isRegister ? languageManager.tr(.authButtonSendCode) : languageManager.tr(.authButtonSignIn))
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
