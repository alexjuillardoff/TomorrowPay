import SwiftUI

/// Réglages : taux de conversion, apparence, couleur d'accent, réinitialisation.
struct SettingsView: View {
    @EnvironmentObject private var rate: ConversionRateStore
    @EnvironmentObject private var appTheme: AppThemePreferenceStore
    @EnvironmentObject private var accentColor: AccentColorPreferenceStore
    @EnvironmentObject private var store: TransactionStore

    @State private var rateText: String = ""
    @FocusState private var rateFocused: Bool
    @State private var showResetConfirm = false

    var body: some View {
        NavigationStack {
            Form {
                rateSection
                appearanceSection
                accentSection
                dataSection
            }
            .navigationTitle(AppTab.settings.title)
            .onAppear { rateText = ConverterViewModel.format(rate.eurosPerPearl) }
            .toolbar {
                ToolbarItem(placement: .keyboard) {
                    HStack {
                        Spacer()
                        Button(String(localized: "OK")) {
                            commitRate()
                            rateFocused = false
                        }
                    }
                }
            }
        }
    }

    // MARK: - Sections

    private var rateSection: some View {
        Section {
            HStack {
                Text("1 Perle =")
                Spacer()
                TextField("0", text: $rateText)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .focused($rateFocused)
                    .onChange(of: rateFocused) { _, isFocused in
                        if !isFocused { commitRate() }
                    }
                Text(verbatim: "€").foregroundStyle(.secondary)
            }
        } header: {
            Text("Taux de conversion")
        } footer: {
            Text("Valeur d'une Perle en euros. Ajuste-la selon l'édition Tomorrowland ; elle sert au convertisseur et au calcul des dépenses.")
        }
    }

    private var appearanceSection: some View {
        Section("Apparence") {
            Picker(String(localized: "Thème"), selection: $appTheme.theme) {
                ForEach(AppTheme.allCases) { theme in
                    Label(theme.localizedTitle, systemImage: theme.systemImage).tag(theme)
                }
            }
        }
    }

    private var accentSection: some View {
        Section("Couleur d'accentuation") {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 5), spacing: 12) {
                ForEach(Array(AccentColorPreferenceStore.presets.enumerated()), id: \.offset) { index, color in
                    Button {
                        accentColor.selection = .preset(index)
                    } label: {
                        Circle()
                            .fill(color)
                            .frame(width: 32, height: 32)
                            .overlay(
                                Circle()
                                    .stroke(Color.primary, lineWidth: accentColor.isSelectedPreset(index) ? 2 : 0)
                                    .padding(-3)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Couleur \(index + 1)"))
                }
            }
            .padding(.vertical, 4)

            ColorPicker(String(localized: "Couleur personnalisée"), selection: accentColor.customColorBinding, supportsOpacity: false)
        }
    }

    private var dataSection: some View {
        Section {
            Button(role: .destructive) {
                showResetConfirm = true
            } label: {
                Label(String(localized: "Réinitialiser les données"), systemImage: "trash")
            }
            .disabled(store.transactions.isEmpty)
        } footer: {
            Text("Supprime toutes les opérations enregistrées. Le taux et l'apparence sont conservés.")
        }
        .confirmationDialog(
            String(localized: "Supprimer toutes les opérations ?"),
            isPresented: $showResetConfirm,
            titleVisibility: .visible
        ) {
            Button(String(localized: "Tout supprimer"), role: .destructive) {
                store.removeAll()
            }
            Button(String(localized: "Annuler"), role: .cancel) {}
        }
    }

    // MARK: - Actions

    private func commitRate() {
        if let value = Formatting.parseDecimal(rateText), value > 0 {
            rate.eurosPerPearl = value
        }
        // Reformate depuis la valeur (éventuellement clampée) réellement stockée.
        rateText = ConverterViewModel.format(rate.eurosPerPearl)
    }
}

#Preview {
    SettingsView()
        .environmentObject(ConversionRateStore.shared)
        .environmentObject(AppThemePreferenceStore.shared)
        .environmentObject(AccentColorPreferenceStore.shared)
        .environmentObject(TransactionStore.shared)
}
