import SwiftUI

struct AuthenticatedPlaceholderView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(LanguageManager.self) private var languageManager
    let user: User
    @Bindable var themeManager: ThemeManager
    let onLogout: () -> Void

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)

        ZStack {
            AuthBackgroundView()

            VStack(spacing: 24) {
                HStack {
                    Spacer()
                    ThemePillSwitcher(themeManager: themeManager)
                }
                .padding(.horizontal, 20)

                Spacer()

                GlassPanel(cornerRadius: 28) {
                    VStack(spacing: 16) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.largeTitle)
                            .foregroundStyle(palette.accent)

                        Text(languageManager.tr(.homeWelcome, user.username))
                            .font(.title2.weight(.bold))
                            .foregroundStyle(palette.primaryText)

                        Text(user.email)
                            .font(.subheadline)
                            .foregroundStyle(palette.secondaryText)

                        Text(languageManager.tr(.homePlaceholderSubtitle))
                            .font(.caption)
                            .foregroundStyle(palette.mutedText)
                            .multilineTextAlignment(.center)
                            .padding(.top, 4)

                        Button {
                            onLogout()
                        } label: {
                            Label(languageManager.tr(.profileLogout), systemImage: "rectangle.portrait.and.arrow.right")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(palette.accentText)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(palette.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 8)
                    }
                    .padding(24)
                }
                .padding(.horizontal, 20)
                .frame(maxWidth: 460)

                Spacer()
            }
        }
    }
}
