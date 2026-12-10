import SwiftUI

struct AccountSwitcherPill: View {
    @Environment(\.colorScheme) private var colorScheme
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

                Text(active?.name ?? "Всі рахунки")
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
        .accessibilityLabel("Обраний рахунок: \(active?.name ?? "Всі рахунки")")
    }
}
