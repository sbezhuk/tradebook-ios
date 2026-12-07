import SwiftUI

struct ContentView: View {
    @State private var authStore = AuthStore()
    @State private var themeManager = ThemeManager()

    var body: some View {
        Group {
            if authStore.isCheckingSession {
                SessionLoadingView()
            } else if let user = authStore.currentUser {
                AuthenticatedPlaceholderView(
                    user: user,
                    themeManager: themeManager,
                    onLogout: { authStore.logout() }
                )
            } else {
                AuthView(authStore: authStore, themeManager: themeManager)
            }
        }
        .preferredColorScheme(themeManager.mode.colorScheme)
        .task {
            await authStore.restoreSession()
        }
    }
}

private struct SessionLoadingView: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)

        ZStack {
            AuthBackgroundView()

            VStack(spacing: 14) {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .font(.title.weight(.bold))
                    .foregroundStyle(palette.accentText)
                    .frame(width: 58, height: 58)
                    .background(palette.accent, in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                ProgressView()
                    .tint(palette.accent)
            }
        }
    }
}

#Preview {
    ContentView()
}
