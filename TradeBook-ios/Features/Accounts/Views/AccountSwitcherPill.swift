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
            HStack(spacing: 8) {
                Circle()
                    .fill(dotColor)
                    .frame(width: 9, height: 9)

                Text(active?.name ?? "Всі рахунки")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(palette.primaryText)
                    .lineLimit(1)

                Image(systemName: "chevron.down")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(palette.mutedText)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background {
                Capsule()
                    .fill(palette.glassSurface)
                    .background(.ultraThinMaterial, in: Capsule())
            }
            .overlay {
                Capsule()
                    .strokeBorder(palette.glassBorder, lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Обраний рахунок: \(active?.name ?? "Всі рахунки")")
    }
}
