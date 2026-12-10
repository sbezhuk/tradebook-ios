import CoreImage.CIFilterBuiltins
import SwiftUI
import UIKit

struct DonationSheetView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss
    @Environment(LanguageManager.self) private var languageManager

    private let walletAddress = "0xdf9740a9b0359c5b69202a3a7108fe7f33bb3871"
    private let context = CIContext()
    private let qrFilter = CIFilter.qrCodeGenerator()

    @State private var isCopied = false

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)

        NavigationStack {
            ZStack {
                AuthBackgroundView()

                ScrollView {
                    VStack(spacing: 20) {
                        // Header icon & subtitle
                        VStack(spacing: 8) {
                            Image(systemName: "heart.fill")
                                .font(.system(size: 24, weight: .semibold))
                                .foregroundStyle(palette.accent)
                                .frame(width: 52, height: 52)
                                .background(palette.accentSoftBackground, in: Circle())
                                .overlay {
                                    Circle()
                                        .strokeBorder(palette.accentSoftBorder, lineWidth: 1)
                                }

                            Text(languageManager.tr(.donationTitle))
                                .font(TradeTypography.sheetTitle)
                                .foregroundStyle(palette.primaryText)

                            Text(languageManager.tr(.donationSubtitle))
                                .font(TradeTypography.label)
                                .foregroundStyle(palette.secondaryText)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 12)
                        }
                        .padding(.top, 4)

                        // Main QR Card
                        VStack(spacing: 16) {
                            // Supported networks pill
                            HStack(spacing: 6) {
                                Image(systemName: "network")
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(palette.accent)
                                Text(languageManager.tr(.donationNetworks))
                                    .font(TradeTypography.caption.weight(.medium))
                                    .foregroundStyle(palette.secondaryText)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.85)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(palette.accentSoftBackground, in: Capsule())
                            .overlay {
                                Capsule()
                                    .strokeBorder(palette.accentSoftBorder, lineWidth: 1)
                            }

                            // QR Code on crisp white card
                            if let qrImage = generateQRCode(from: walletAddress) {
                                Image(uiImage: qrImage)
                                    .interpolation(.none)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 200, height: 200)
                                    .padding(14)
                                    .background(Color.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                                    .shadow(color: Color.black.opacity(0.08), radius: 12, y: 4)
                            }

                            // Formatted Address
                            VStack(spacing: 6) {
                                Text(languageManager.tr(.donationWalletAddress))
                                    .font(TradeTypography.caption)
                                    .foregroundStyle(palette.mutedText)

                                formattedAddressText(palette: palette)
                                    .font(.system(size: 13, weight: .medium, design: .monospaced))
                                    .multilineTextAlignment(.center)
                                    .textSelection(.enabled)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 10)
                                    .frame(maxWidth: .infinity)
                                    .background(palette.inputBackground, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .strokeBorder(palette.inputBorder, lineWidth: 1)
                                    }
                            }

                            // Copy Button
                            Button {
                                copyAddress()
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: isCopied ? "checkmark.circle.fill" : "doc.on.doc")
                                        .font(.system(size: 15, weight: .semibold))
                                    Text(languageManager.tr(isCopied ? .donationCopied : .donationCopy))
                                        .font(TradeTypography.bodyMedium.weight(.semibold))
                                }
                                .foregroundStyle(isCopied ? palette.successText : palette.accentText)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(
                                    isCopied ? palette.successBackground : palette.accent,
                                    in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                                )
                                .overlay {
                                    if isCopied {
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .strokeBorder(palette.successBorder, lineWidth: 1)
                                    }
                                }
                            }
                            .buttonStyle(.plain)
                            .animation(.easeInOut(duration: 0.2), value: isCopied)
                        }
                        .padding(20)
                        .background(palette.glassSurface, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 22, style: .continuous)
                                .strokeBorder(palette.glassBorder, lineWidth: 1)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 16)
                }
            }
            .navigationTitle(languageManager.tr(.donationNavTitle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(languageManager.tr(.commonDone)) {
                        dismiss()
                    }
                    .foregroundStyle(palette.accent)
                }
            }
        }
    }

    private func formattedAddressText(palette: TradeBookTheme.Palette) -> Text {
        let prefix = String(walletAddress.prefix(8))
        let middle = String(walletAddress.dropFirst(8).dropLast(6))
        let suffix = String(walletAddress.suffix(6))

        return Text(prefix).foregroundColor(palette.primaryText).bold()
            + Text(middle).foregroundColor(palette.secondaryText)
            + Text(suffix).foregroundColor(palette.primaryText).bold()
    }

    private func copyAddress() {
        UIPasteboard.general.string = walletAddress
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        isCopied = true

        Task {
            try? await Task.sleep(for: .seconds(2))
            isCopied = false
        }
    }

    private func generateQRCode(from string: String) -> UIImage? {
        qrFilter.message = Data(string.utf8)
        qrFilter.correctionLevel = "M"

        guard let outputImage = qrFilter.outputImage else { return nil }
        let scaledImage = outputImage.transformed(by: CGAffineTransform(scaleX: 10, y: 10))
        guard let cgImage = context.createCGImage(scaledImage, from: scaledImage.extent) else { return nil }
        return UIImage(cgImage: cgImage)
    }
}
