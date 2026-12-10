import SwiftUI

struct ThemePickerSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(LanguageManager.self) private var languageManager
    @Bindable var themeManager: ThemeManager

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)

        NavigationStack {
            ZStack {
                AuthBackgroundView()

                VStack(spacing: 0) {
                    ForEach(Array(ThemeMode.allCases.enumerated()), id: \.element.id) { index, mode in
                        let isSelected = themeManager.mode == mode

                        Button {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                themeManager.mode = mode
                            }
                            dismiss()
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: mode.systemImage)
                                    .font(.system(size: 15, weight: .semibold))
                                    .foregroundStyle(isSelected ? palette.accentText : palette.accent)
                                    .frame(width: 36, height: 36)
                                    .background(
                                        isSelected ? palette.accent : palette.accentSoftBackground,
                                        in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    )

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(languageManager.tr(mode.titleKey))
                                        .font(TradeTypography.bodyMedium)
                                        .foregroundStyle(palette.primaryText)
                                    Text(languageManager.tr(mode.subtitleKey))
                                        .font(TradeTypography.caption)
                                        .foregroundStyle(palette.mutedText)
                                }

                                Spacer()

                                if isSelected {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 18))
                                        .foregroundStyle(palette.accent)
                                }
                            }
                            .padding(.vertical, 12)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if index < ThemeMode.allCases.count - 1 {
                            Divider().overlay(palette.divider)
                        }
                    }

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
            }
            .navigationTitle(languageManager.tr(.themeTitle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(languageManager.tr(.commonDone)) {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.height(290)])
        .presentationDragIndicator(.visible)
    }
}
