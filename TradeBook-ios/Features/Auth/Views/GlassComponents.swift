import SwiftUI

struct AuthBackgroundView: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)

        ZStack {
            LinearGradient(
                colors: [
                    palette.backgroundGradientTop,
                    palette.backgroundGradientMiddle,
                    palette.backgroundGradientBottom,
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            RadialGradient(
                colors: [palette.radialGlowPrimary, .clear],
                center: UnitPoint(x: 0.5, y: 0.16),
                startRadius: 10,
                endRadius: 340
            )

            RadialGradient(
                colors: [palette.radialGlowSecondary, .clear],
                center: UnitPoint(x: 0.5, y: 0.45),
                startRadius: 20,
                endRadius: 420
            )
        }
        .drawingGroup()
        .ignoresSafeArea()
    }
}

struct GlassPanel<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    var cornerRadius: CGFloat = 28
    var useMaterial: Bool = false
    @ViewBuilder let content: () -> Content

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)

        content()
            .background {
                if useMaterial {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(palette.glassSurface)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                } else {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(palette.glassSurface)
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(palette.glassBorder, lineWidth: 1)
            }
    }
}

struct GlassTextField: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(LanguageManager.self) private var languageManager

    let label: String
    let placeholder: String
    let systemImage: String
    @Binding var text: String
    var isSecure = false
    var keyboardType: UIKeyboardType = .default
    var textContentType: UITextContentType? = nil
    var isFocused: Bool = false

    @State private var isPasswordVisible = false

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)

        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(TradeTypography.label)
                .foregroundStyle(palette.secondaryText)

            HStack(spacing: 9) {
                Image(systemName: systemImage)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(palette.mutedText)
                    .frame(width: 16)

                Group {
                    if isSecure && !isPasswordVisible {
                        SecureField(
                            "",
                            text: $text,
                            prompt: Text(placeholder)
                                .font(TradeTypography.body)
                                .foregroundStyle(palette.mutedText)
                        )
                    } else {
                        TextField(
                            "",
                            text: $text,
                            prompt: Text(placeholder)
                                .font(TradeTypography.body)
                                .foregroundStyle(palette.mutedText)
                        )
                        .keyboardType(keyboardType)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    }
                }
                .textContentType(textContentType)
                .font(TradeTypography.body)
                .foregroundStyle(palette.primaryText)
                .frame(maxWidth: .infinity, minHeight: 22, alignment: .leading)

                if isSecure {
                    Button(
                        languageManager.tr(isPasswordVisible ? .authFieldHidePassword : .authFieldShowPassword),
                        systemImage: isPasswordVisible ? "eye.slash" : "eye"
                    ) {
                        isPasswordVisible.toggle()
                    }
                    .labelStyle(.iconOnly)
                    .font(.system(size: 13))
                    .foregroundStyle(palette.mutedText)
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 42)
            .background {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(palette.inputBackground)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(
                        isFocused ? palette.inputFocusedBorder : palette.inputBorder,
                        lineWidth: isFocused ? 1.25 : 1
                    )
            }
        }
    }
}

struct GlassTextEditor: View {
    @Environment(\.colorScheme) private var colorScheme

    let label: String
    let placeholder: String
    @Binding var text: String
    var minHeight: CGFloat = 96

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)

        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(TradeTypography.label)
                .foregroundStyle(palette.secondaryText)

            TextField(
                "",
                text: $text,
                prompt: Text(placeholder)
                    .font(TradeTypography.body)
                    .foregroundStyle(palette.mutedText),
                axis: .vertical
            )
            .lineLimit(4...10)
            .font(TradeTypography.body)
            .foregroundStyle(palette.primaryText)
            .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .topLeading)
            .padding(12)
            .background {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(palette.inputBackground)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(palette.inputBorder, lineWidth: 1)
            }
        }
    }
}

struct GlassDateField: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.locale) private var locale

    let label: String
    let systemImage: String
    @Binding var date: Date

    @State private var isExpanded = false

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)

        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(TradeTypography.label)
                .foregroundStyle(palette.secondaryText)

            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(spacing: 9) {
                    Image(systemName: systemImage)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(palette.mutedText)
                        .frame(width: 16)

                    Text(date.formatted(Date.FormatStyle(date: .abbreviated, time: .shortened, locale: locale)))
                        .font(TradeTypography.numericSmall)
                        .foregroundStyle(palette.primaryText)

                    Spacer()

                    Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.mutedText)
                }
                .padding(.horizontal, 12)
                .frame(height: 42)
                .background {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(palette.inputBackground)
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(
                            isExpanded ? palette.inputFocusedBorder : palette.inputBorder,
                            lineWidth: isExpanded ? 1.25 : 1
                        )
                }
            }
            .buttonStyle(.plain)

            if isExpanded {
                DatePicker(
                    label,
                    selection: $date,
                    displayedComponents: [.date, .hourAndMinute]
                )
                .datePickerStyle(.graphical)
                .labelsHidden()
                .tint(palette.accent)
                .padding(10)
                .background {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(palette.inputBackground)
                }
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(palette.inputBorder, lineWidth: 1)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }
}

struct StatusBanner: View {
    @Environment(\.colorScheme) private var colorScheme

    enum Kind {
        case error
        case success
    }

    let kind: Kind
    let message: String

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)
        let bg = kind == .error ? palette.errorBackground : palette.successBackground
        let border = kind == .error ? palette.errorBorder : palette.successBorder
        let text = kind == .error ? palette.errorText : palette.successText
        let icon = kind == .error ? "exclamationmark.triangle.fill" : "checkmark.circle.fill"

        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon)
                .font(.caption)
                .padding(.top, 2)
            Text(message)
                .font(.caption)
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(text)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(bg, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(border, lineWidth: 1)
        }
    }
}

struct GlassSegmentedPicker<Option: Hashable & Identifiable>: View {
    @Environment(\.colorScheme) private var colorScheme
    let options: [Option]
    @Binding var selection: Option
    let titleProvider: (Option) -> String

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)

        HStack(spacing: 4) {
            ForEach(options) { option in
                let isSelected = selection == option
                Button {
                    withAnimation(.easeInOut(duration: 0.16)) {
                        selection = option
                    }
                } label: {
                    Text(titleProvider(option))
                        .font(TradeTypography.label.weight(isSelected ? .semibold : .medium))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .foregroundStyle(isSelected ? palette.accentText : palette.secondaryText)
                        .frame(maxWidth: .infinity)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 8)
                        .background {
                            if isSelected {
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(palette.accent)
                            }
                        }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(palette.inputBackground, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(palette.inputBorder, lineWidth: 1)
        }
    }
}
