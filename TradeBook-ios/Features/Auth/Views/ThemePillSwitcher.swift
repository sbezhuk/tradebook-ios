import SwiftUI

struct ThemePillSwitcher: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(LanguageManager.self) private var languageManager
    @Bindable var themeManager: ThemeManager

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)

        HStack(spacing: 4) {
            ForEach(ThemeMode.allCases) { mode in
                let isActive = themeManager.mode == mode
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        themeManager.mode = mode
                    }
                } label: {
                    Image(systemName: mode.systemImage)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(isActive ? palette.accentText : palette.secondaryText)
                        .frame(width: 30, height: 28)
                        .background {
                            if isActive {
                                Capsule()
                                    .fill(palette.accent)
                            }
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(languageManager.tr(mode.titleKey))
                .accessibilityAddTraits(isActive ? .isSelected : [])
            }
        }
        .padding(4)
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
}
