import SwiftUI

struct AuthView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(LanguageManager.self) private var languageManager
    @Bindable var themeManager: ThemeManager
    @State private var viewModel: AuthViewModel

    init(authStore: AuthStore, themeManager: ThemeManager) {
        self.themeManager = themeManager
        self._viewModel = State(initialValue: AuthViewModel(authStore: authStore))
    }

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)

        ZStack {
            AuthBackgroundView()

            ScrollView {
                VStack(spacing: 24) {
                    HStack {
                        Spacer()
                        ThemePillSwitcher(themeManager: themeManager)
                    }

                    // Brand Header
                    VStack(spacing: 10) {
                        Image(systemName: "chart.line.uptrend.xyaxis")
                            .font(.title.weight(.bold))
                            .foregroundStyle(palette.accentText)
                            .frame(width: 58, height: 58)
                            .background(palette.accent, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .shadow(color: palette.accent.opacity(0.45), radius: 20, x: 0, y: 8)

                        Text(languageManager.tr(.appName))
                            .font(.largeTitle.weight(.bold))
                            .foregroundStyle(palette.primaryText)

                        Text(languageManager.tr(.authTagline))
                            .font(.caption)
                            .foregroundStyle(palette.mutedText)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 8)

                    // Main Glass Card
                    GlassPanel(cornerRadius: 28) {
                        VStack(spacing: 20) {
                            if viewModel.step == .form {
                                AuthFormView(viewModel: viewModel)
                            } else {
                                OTPVerificationView(viewModel: viewModel)
                            }

                            Divider()
                                .overlay(palette.divider)

                            HStack(spacing: 6) {
                                Image(systemName: "checkmark.circle")
                                    .foregroundStyle(palette.accent)
                                Text(languageManager.tr(.authFooterSecurity))
                                    .foregroundStyle(palette.mutedText)
                            }
                            .font(.caption2)
                        }
                        .padding(24)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                .frame(maxWidth: 460)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }
}
