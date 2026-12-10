import SwiftUI

struct AccountSwitcherPill: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(LanguageManager.self) private var languageManager
    let accountsStore: AccountsStore
    let onTap: () -> Void

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)
        let active = accountsStore.activeAccount
        let dotColor = active.map { Color(hexString: $0.color) } ?? palette.accent

        Button(action: onTap) {
            HStack(spacing: 6) {
                Circle()
                    .fill(dotColor)
                    .frame(width: 8, height: 8)

                Text(active?.name ?? languageManager.tr(.accountsAll))
                    .font(TradeTypography.label.weight(.semibold))
                    .foregroundStyle(palette.primaryText)
                    .lineLimit(1)
                    .fixedSize()

                Image(systemName: "chevron.down")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(palette.mutedText)
            }
            .padding(.horizontal, 4)
        }
        .accessibilityLabel(languageManager.tr(.accountsSelectedA11y, active?.name ?? languageManager.tr(.accountsAll)))
    }
}
