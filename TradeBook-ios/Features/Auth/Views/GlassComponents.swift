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

        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.caption.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            HStack(spacing: 10) {
                Image(systemName: systemImage)
                    .font(.subheadline)
                    .foregroundStyle(palette.mutedText)
                    .frame(width: 18)

                Group {
                    if isSecure && !isPasswordVisible {
                        SecureField(placeholder, text: $text)
                    } else {
                        TextField(placeholder, text: $text)
                            .keyboardType(keyboardType)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                    }
                }
                .textContentType(textContentType)
                .font(.subheadline)
                .foregroundStyle(palette.primaryText)

                if isSecure {
                    Button(
                        isPasswordVisible ? "Сховати пароль" : "Показати пароль",
                        systemImage: isPasswordVisible ? "eye.slash" : "eye"
                    ) {
                        isPasswordVisible.toggle()
                    }
                    .labelStyle(.iconOnly)
                    .font(.subheadline)
                    .foregroundStyle(palette.mutedText)
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(palette.inputBackground)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(
                        isFocused ? palette.inputFocusedBorder : palette.inputBorder,
                        lineWidth: isFocused ? 1.5 : 1
                    )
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
