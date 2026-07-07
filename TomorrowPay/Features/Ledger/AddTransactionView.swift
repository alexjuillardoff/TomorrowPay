import SwiftUI
import UIKit

/// Feuille d'ajout d'une opération : recharge (euros ↔ Perles) ou achat (Perles).
struct AddTransactionView: View {
    /// Champ actif d'une recharge — sert à ne synchroniser que le champ dépendant
    /// (évite les boucles de mise à jour), comme dans le convertisseur.
    private enum Field { case euros, pearls }

    @EnvironmentObject private var store: TransactionStore
    @EnvironmentObject private var rate: ConversionRateStore
    @Environment(\.dismiss) private var dismiss

    @State private var kind: TransactionKind = .topUp
    @State private var date: Date = Date()
    @State private var label: String = ""
    @State private var pearlsText: String = ""
    @State private var eurosText: String = ""
    @State private var category: TransactionCategory = .drink

    @FocusState private var focusedField: Field?

    private var pearls: Double? { Formatting.parseDecimal(pearlsText) }
    private var euros: Double? { Formatting.parseDecimal(eurosText) }

    private var canSave: Bool {
        guard let pearls, pearls > 0 else { return false }
        switch kind {
        case .topUp:    return (euros ?? 0) > 0
        case .purchase: return true
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker(String(localized: "Type d'opération"), selection: $kind) {
                        ForEach(TransactionKind.allCases) { kind in
                            Text(kind.localizedTitle).tag(kind)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                if kind == .topUp {
                    topUpSection
                } else {
                    purchaseSection
                }

                Section {
                    DatePicker(String(localized: "Date"), selection: $date)
                    TextField(String(localized: "Libellé (optionnel)"), text: $label)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(String(localized: "Nouvelle opération"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(String(localized: "Annuler")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Ajouter")) { save() }
                        .disabled(!canSave)
                }
            }
            .task { UIApplication.shared.installTapToDismissKeyboard() }
        }
    }

    // MARK: - Sections

    private var topUpSection: some View {
        Section {
            HStack {
                Text("Euros payés")
                Spacer()
                TextField("0", text: $eurosText)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .focused($focusedField, equals: .euros)
                Text(verbatim: "€").foregroundStyle(.secondary)
            }
            HStack {
                Text("Perles créditées")
                Spacer()
                TextField("0", text: $pearlsText)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .focused($focusedField, equals: .pearls)
                Text("Perles").foregroundStyle(.secondary)
            }
        } footer: {
            Text("Saisis les euros payés **ou** les Perles créditées — l'autre se calcule au taux (\(Formatting.rate(rate.eurosPerPearl))). Ajuste librement si tu as reçu un bonus.")
        }
        // Synchronise le champ dépendant selon celui qu'on édite (bidirectionnel).
        .onChange(of: eurosText) {
            guard focusedField == .euros, let euros else { return }
            pearlsText = ConverterViewModel.format(rate.pearls(forEuros: euros))
        }
        .onChange(of: pearlsText) {
            guard focusedField == .pearls, let pearls else { return }
            eurosText = ConverterViewModel.format(rate.euros(forPearls: pearls))
        }
    }

    private var purchaseSection: some View {
        Section {
            HStack {
                Text("Perles dépensées")
                Spacer()
                TextField("0", text: $pearlsText)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                Text("Perles").foregroundStyle(.secondary)
            }
            Picker(String(localized: "Catégorie"), selection: $category) {
                ForEach(TransactionCategory.allCases) { category in
                    Label(category.localizedTitle, systemImage: category.systemImage).tag(category)
                }
            }
        } footer: {
            if let pearls, pearls > 0 {
                Text("Équivalent : \(Formatting.euros(rate.euros(forPearls: pearls)))")
            }
        }
    }

    // MARK: - Actions

    private func save() {
        guard let pearls, pearls > 0 else { return }
        let trimmedLabel = label.trimmingCharacters(in: .whitespacesAndNewlines)

        let transaction: Transaction
        switch kind {
        case .topUp:
            transaction = Transaction(
                date: date,
                kind: .topUp,
                pearls: pearls,
                euros: euros,
                label: trimmedLabel.isEmpty ? String(localized: "Recharge") : trimmedLabel
            )
        case .purchase:
            transaction = Transaction(
                date: date,
                kind: .purchase,
                pearls: pearls,
                euros: nil,
                label: trimmedLabel.isEmpty ? category.localizedTitle : trimmedLabel,
                category: category
            )
        }
        store.add(transaction)
        dismiss()
    }
}

#Preview {
    AddTransactionView()
        .environmentObject(TransactionStore.shared)
        .environmentObject(ConversionRateStore.shared)
}
