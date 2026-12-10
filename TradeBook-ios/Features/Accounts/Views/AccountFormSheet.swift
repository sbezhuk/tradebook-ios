import SwiftUI

struct AccountFormSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme
    @Environment(LanguageManager.self) private var languageManager

    let accountsStore: AccountsStore
    let editingAccount: TradingAccount?

    @State private var name = ""
    @State private var platform: AccountPlatform = .hyperliquid
    @State private var accountType: AccountType = .futures
    @State private var colorHex = AccountColorPresets.all[0]
    @State private var isDefault = false
    @State private var isSaving = false
    @State private var errorMessage: String?

    init(accountsStore: AccountsStore, editingAccount: TradingAccount? = nil) {
        self.accountsStore = accountsStore
        self.editingAccount = editingAccount
        if let acc = editingAccount {
            _name = State(initialValue: acc.name)
            _platform = State(initialValue: AccountPlatform.normalized(acc.platform))
            _accountType = State(initialValue: AccountType(rawValue: acc.accountType.uppercased()) ?? .personal)
            _colorHex = State(initialValue: acc.color.isEmpty ? AccountColorPresets.all[0] : acc.color)
            _isDefault = State(initialValue: acc.isDefault)
        }
    }

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)

        NavigationStack {
            ZStack {
                AuthBackgroundView()

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        if let errorMessage {
                            StatusBanner(kind: .error, message: errorMessage)
                        }

                        VStack(alignment: .leading, spacing: 14) {
                            sectionTitle(languageManager.tr(.accountsFormSectionGeneral), palette: palette)

                            GlassTextField(
                                label: languageManager.tr(.accountsFormName),
                                placeholder: languageManager.tr(.accountsFormNamePlaceholder),
                                systemImage: "briefcase",
                                text: $name
                            )

                            VStack(alignment: .leading, spacing: 6) {
                                Text(languageManager.tr(.accountsFormPlatform))
                                    .font(TradeTypography.label)
                                    .foregroundStyle(palette.secondaryText)

                                GlassSegmentedPicker(
                                    options: AccountPlatform.allCases,
                                    selection: $platform
                                ) { $0.title }
                            }

                            VStack(alignment: .leading, spacing: 6) {
                                Text(languageManager.tr(.accountsFormType))
                                    .font(TradeTypography.label)
                                    .foregroundStyle(palette.secondaryText)

                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        ForEach(AccountType.allCases) { type in
                                            let selected = accountType == type
                                            Button {
                                                accountType = type
                                            } label: {
                                                Text(languageManager.tr(type.titleKey))
                                                    .font(TradeTypography.label.weight(selected ? .semibold : .medium))
                                                    .foregroundStyle(selected ? palette.accentText : palette.secondaryText)
                                                    .padding(.horizontal, 12)
                                                    .padding(.vertical, 7)
                                                    .background(
                                                        selected ? palette.accent : palette.inputBackground,
                                                        in: Capsule()
                                                    )
                                                    .overlay {
                                                        Capsule()
                                                            .strokeBorder(selected ? .clear : palette.inputBorder, lineWidth: 1)
                                                    }
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    }
                                }
                            }
                        }

                        Divider().overlay(palette.divider)

                        VStack(alignment: .leading, spacing: 14) {
                            sectionTitle(languageManager.tr(.accountsFormSectionAppearance), palette: palette)

                            VStack(alignment: .leading, spacing: 8) {
                                Text(languageManager.tr(.accountsFormColor))
                                    .font(TradeTypography.label)
                                    .foregroundStyle(palette.secondaryText)

                                HStack(spacing: 12) {
                                    ForEach(AccountColorPresets.all, id: \.self) { hex in
                                        let selected = colorHex.lowercased() == hex.lowercased()
                                        Button {
                                            colorHex = hex
                                        } label: {
                                            Circle()
                                                .fill(Color(hexString: hex))
                                                .frame(width: 30, height: 30)
                                                .overlay {
                                                    if selected {
                                                        Circle()
                                                            .strokeBorder(palette.primaryText, lineWidth: 2.5)
                                                    }
                                                }
                                        }
                                        .buttonStyle(.plain)
                                        .accessibilityLabel(languageManager.tr(.accountsFormColorA11y, hex))
                                    }
                                }
                            }

                            Toggle(isOn: $isDefault) {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(languageManager.tr(.accountsFormDefaultToggle))
                                        .font(TradeTypography.bodyMedium)
                                        .foregroundStyle(palette.primaryText)
                                    Text(languageManager.tr(.accountsFormDefaultSubtitle))
                                        .font(TradeTypography.caption)
                                        .foregroundStyle(palette.mutedText)
                                }
                            }
                            .tint(palette.accent.opacity(0.85))
                        }

                        Button {
                            Task {
                                await save()
                            }
                        } label: {
                            HStack(spacing: 8) {
                                if isSaving {
                                    ProgressView()
                                        .tint(palette.accentText)
                                        .controlSize(.small)
                                }
                                Text(languageManager.tr(editingAccount == nil ? .accountsFormCreateButton : .commonSaveChanges))
                                    .font(TradeTypography.bodyMedium.weight(.bold))
                            }
                            .foregroundStyle(palette.accentText)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(palette.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .disabled(isSaving)
                        .padding(.top, 4)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 20)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationTitle(languageManager.tr(editingAccount == nil ? .accountsFormNewTitle : .accountsFormEditTitle))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(languageManager.tr(.commonCancel)) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(languageManager.tr(.commonSave)) {
                        Task { await save() }
                    }
                    .tint(palette.accent)
                    .disabled(isSaving)
                }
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

    private func save() async {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else {
            errorMessage = languageManager.tr(.accountsFormErrorEmptyName)
            return
        }

        errorMessage = nil
        isSaving = true
        defer { isSaving = false }

        do {
            if let editingAccount {
                try await accountsStore.updateAccount(
                    id: editingAccount.id,
                    name: cleanName,
                    platform: platform,
                    accountType: accountType,
                    color: colorHex,
                    isDefault: isDefault
                )
            } else {
                try await accountsStore.createAccount(
                    name: cleanName,
                    platform: platform,
                    accountType: accountType,
                    color: colorHex,
                    isDefault: isDefault
                )
            }
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
