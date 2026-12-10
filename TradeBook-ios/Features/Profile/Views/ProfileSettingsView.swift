import SwiftUI

struct ProfileSettingsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(LanguageManager.self) private var languageManager

    let user: User
    @Bindable var themeManager: ThemeManager
    let accountsStore: AccountsStore
    @Bindable var analyticsStore: AnalyticsStore
    @Bindable var tradesStore: TradesStore
    let onOpenAccounts: () -> Void
    let onOpenDeposits: () -> Void
    let onLogout: () -> Void

    @State private var isThemeSheetPresented = false
    @State private var isDonationSheetPresented = false

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)

        NavigationStack {
            ZStack {
                AuthBackgroundView()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        // 1. User Identity Header
                        HStack(spacing: 14) {
                            Text(String(user.username.prefix(2)).uppercased())
                                .font(TradeTypography.sheetTitle)
                                .foregroundStyle(palette.accentText)
                                .frame(width: 52, height: 52)
                                .background(palette.accent, in: Circle())

                            VStack(alignment: .leading, spacing: 3) {
                                Text(user.username)
                                    .font(TradeTypography.sheetTitle)
                                    .foregroundStyle(palette.primaryText)
                                Text(user.email)
                                    .font(TradeTypography.label)
                                    .foregroundStyle(palette.secondaryText)
                            }

                            Spacer()
                        }

                        Divider().overlay(palette.divider)

                        // 2. Capital & Accounts
                        VStack(alignment: .leading, spacing: 14) {
                            sectionTitle(languageManager.tr(.profileSectionCapital), palette: palette)

                            Button(action: onOpenAccounts) {
                                HStack(spacing: 12) {
                                    Image(systemName: "briefcase")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(palette.accent)
                                        .frame(width: 32, height: 32)
                                        .background(palette.accentSoftBackground, in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(languageManager.tr(.profileAccountsTitle))
                                            .font(TradeTypography.bodyMedium)
                                            .foregroundStyle(palette.primaryText)
                                        Text(accountsStore.activeAccount?.name ?? languageManager.tr(.profileAccountsAllCount, accountsStore.accounts.count))
                                            .font(TradeTypography.caption)
                                            .foregroundStyle(palette.mutedText)
                                    }

                                    Spacer()

                                    Text(TradeFormatters.currency(accountsStore.displayedBalance))
                                        .font(TradeTypography.numericSmall)
                                        .foregroundStyle(palette.secondaryText)

                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(palette.mutedText)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            Divider().overlay(palette.divider)

                            Button(action: onOpenDeposits) {
                                HStack(spacing: 12) {
                                    Image(systemName: "wallet.bifold")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(palette.accent)
                                        .frame(width: 32, height: 32)
                                        .background(palette.accentSoftBackground, in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(languageManager.tr(.profileDepositsTitle))
                                            .font(TradeTypography.bodyMedium)
                                            .foregroundStyle(palette.primaryText)
                                        Text(languageManager.tr(.profileDepositsSubtitle))
                                            .font(TradeTypography.caption)
                                            .foregroundStyle(palette.mutedText)
                                    }

                                    Spacer()

                                    Text(TradeFormatters.currency(accountsStore.displayedDeposits))
                                        .font(TradeTypography.numericSmall)
                                        .foregroundStyle(palette.secondaryText)

                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(palette.mutedText)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            Divider().overlay(palette.divider)

                            NavigationLink {
                                PsychologyView(
                                    accountsStore: accountsStore,
                                    analyticsStore: analyticsStore,
                                    tradesStore: tradesStore
                                )
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "brain.head.profile")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(palette.accent)
                                        .frame(width: 32, height: 32)
                                        .background(palette.accentSoftBackground, in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(languageManager.tr(.profilePsychologyTitle))
                                            .font(TradeTypography.bodyMedium)
                                            .foregroundStyle(palette.primaryText)
                                        Text(languageManager.tr(.profilePsychologySubtitle))
                                            .font(TradeTypography.caption)
                                            .foregroundStyle(palette.mutedText)
                                    }

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(palette.mutedText)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }

                        Divider().overlay(palette.divider)

                        // 3. App Settings
                        VStack(alignment: .leading, spacing: 14) {
                            sectionTitle(languageManager.tr(.profileSectionSettings), palette: palette)

                            Button {
                                isThemeSheetPresented = true
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: themeManager.mode.systemImage)
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(palette.accent)
                                        .frame(width: 32, height: 32)
                                        .background(palette.accentSoftBackground, in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(languageManager.tr(.profileThemeTitle))
                                            .font(TradeTypography.bodyMedium)
                                            .foregroundStyle(palette.primaryText)
                                        Text(languageManager.tr(themeManager.mode.titleKey))
                                            .font(TradeTypography.caption)
                                            .foregroundStyle(palette.mutedText)
                                    }

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(palette.mutedText)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            Divider().overlay(palette.divider)

                            Menu {
                                ForEach(AppLanguage.allCases) { option in
                                    Button {
                                        languageManager.language = option
                                    } label: {
                                        if languageManager.language == option {
                                            Label(languageManager.tr(option.titleKey), systemImage: "checkmark")
                                        } else {
                                            Text(languageManager.tr(option.titleKey))
                                        }
                                    }
                                }
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "globe")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(palette.accent)
                                        .frame(width: 32, height: 32)
                                        .background(palette.accentSoftBackground, in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(languageManager.tr(.profileLanguageTitle))
                                            .font(TradeTypography.bodyMedium)
                                            .foregroundStyle(palette.primaryText)
                                        Text(languageManager.tr(languageManager.language.titleKey))
                                            .font(TradeTypography.caption)
                                            .foregroundStyle(palette.mutedText)
                                    }

                                    Spacer()

                                    Image(systemName: "chevron.up.chevron.down")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(palette.mutedText)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)

                            Divider().overlay(palette.divider)

                            HStack {
                                Label(languageManager.tr(.profileApiServer), systemImage: "server.rack")
                                    .font(TradeTypography.bodyMedium)
                                    .foregroundStyle(palette.primaryText)
                                Spacer()
                                Text(APIConfig.baseURL.host() ?? "63.177.70.251")
                                    .font(TradeTypography.numericCaption)
                                    .foregroundStyle(palette.mutedText)
                            }

                            if let docsURL = URL(string: "http://63.177.70.251/docs") {
                                Divider().overlay(palette.divider)

                                Link(destination: docsURL) {
                                    HStack {
                                        Label(languageManager.tr(.profileOpenapiDocs), systemImage: "doc.text")
                                            .font(TradeTypography.bodyMedium)
                                            .foregroundStyle(palette.primaryText)
                                        Spacer()
                                        Image(systemName: "arrow.up.right.square")
                                            .font(.system(size: 13))
                                            .foregroundStyle(palette.accent)
                                    }
                                }
                            }
                        }

                        Divider().overlay(palette.divider)

                        // 4. Support & Donations
                        VStack(alignment: .leading, spacing: 14) {
                            sectionTitle(languageManager.tr(.profileSectionSupport), palette: palette)

                            Button {
                                isDonationSheetPresented = true
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "heart.fill")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(palette.accent)
                                        .frame(width: 32, height: 32)
                                        .background(palette.accentSoftBackground, in: RoundedRectangle(cornerRadius: 9, style: .continuous))

                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(languageManager.tr(.profileSupportTitle))
                                            .font(TradeTypography.bodyMedium)
                                            .foregroundStyle(palette.primaryText)
                                        Text(languageManager.tr(.profileSupportSubtitle))
                                            .font(TradeTypography.caption)
                                            .foregroundStyle(palette.mutedText)
                                    }

                                    Spacer()

                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(palette.mutedText)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }

                        Divider().overlay(palette.divider)

                        // 5. Logout
                        Button(action: onLogout) {
                            Label(languageManager.tr(.profileLogout), systemImage: "rectangle.portrait.and.arrow.right")
                                .font(TradeTypography.bodyMedium.weight(.bold))
                                .foregroundStyle(palette.errorText)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(palette.errorBackground, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                .overlay {
                                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                                        .strokeBorder(palette.errorBorder, lineWidth: 1)
                                }
                        }
                        .buttonStyle(.plain)
                        .padding(.top, 4)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 20)
                }
            }
            .navigationTitle(languageManager.tr(.profileTitle))
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $isThemeSheetPresented) {
                ThemePickerSheet(themeManager: themeManager)
            }
            .sheet(isPresented: $isDonationSheetPresented) {
                DonationSheetView()
            }
        }
    }

    private func sectionTitle(_ title: String, palette: TradeBookTheme.Palette) -> some View {
        Text(title)
            .font(TradeTypography.sectionHeader)
            .textCase(.uppercase)
            .tracking(0.6)
            .foregroundStyle(palette.mutedText)
    }
}
