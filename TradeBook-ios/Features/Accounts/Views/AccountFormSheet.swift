import SwiftUI

struct AccountFormSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var colorScheme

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
                    VStack(spacing: 18) {
                        if let errorMessage {
                            StatusBanner(kind: .error, message: errorMessage)
                        }

                        GlassPanel(cornerRadius: 22) {
                            VStack(alignment: .leading, spacing: 16) {
                                GlassTextField(
                                    label: "Назва рахунку",
                                    placeholder: "Напр. Hyperliquid Main",
                                    systemImage: "briefcase",
                                    text: $name
                                )

                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Платформа")
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(palette.secondaryText)

                                    Picker("Платформа", selection: $platform) {
                                        ForEach(AccountPlatform.allCases) { item in
                                            Text(item.title).tag(item)
                                        }
                                    }
                                    .pickerStyle(.segmented)
                                }

                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Тип рахунку")
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(palette.secondaryText)

                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack(spacing: 8) {
                                            ForEach(AccountType.allCases) { type in
                                                let selected = accountType == type
                                                Button {
                                                    accountType = type
                                                } label: {
                                                    Text(type.title)
                                                        .font(.caption.weight(.semibold))
                                                        .foregroundStyle(selected ? palette.accentText : palette.secondaryText)
                                                        .padding(.horizontal, 12)
                                                        .padding(.vertical, 8)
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

                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Колір індикатора")
                                        .font(.caption.weight(.medium))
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
                                            .accessibilityLabel("Колір \(hex)")
                                        }
                                    }
                                }

                                Toggle(isOn: $isDefault) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Основний рахунок")
                                            .font(.subheadline.weight(.medium))
                                            .foregroundStyle(palette.primaryText)
                                        Text("Використовувати за замовчуванням для нових угод")
                                            .font(.caption2)
                                            .foregroundStyle(palette.mutedText)
                                    }
                                }
                                .tint(palette.accent)
                            }
                            .padding(20)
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
                                Text(editingAccount == nil ? "Створити рахунок" : "Зберегти зміни")
                                    .font(.subheadline.weight(.bold))
                            }
                            .foregroundStyle(palette.accentText)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(palette.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                        .disabled(isSaving)
                    }
                    .padding(20)
                }
            }
            .navigationTitle(editingAccount == nil ? "Новий рахунок" : "Редагувати рахунок")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Скасувати") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func save() async {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanName.isEmpty else {
            errorMessage = "Введіть назву рахунку"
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
