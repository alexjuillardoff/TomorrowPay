import SwiftUI

/// Fiche détail d'une opération, présentée en feuille depuis le carnet.
/// Reprend les codes d'une app bancaire : montant en tête, puis un récapitulatif
/// ligne à ligne, et une action de suppression.
struct TransactionDetailView: View {
    let transaction: Transaction
    let eurosPerPearl: Double

    @EnvironmentObject private var store: TransactionStore
    @Environment(\.dismiss) private var dismiss
    @State private var isConfirmingDelete = false

    private var isTopUp: Bool { transaction.kind == .topUp }

    private var iconColor: Color {
        isTopUp ? .green : (transaction.category?.color ?? .accentColor)
    }

    private var iconName: String {
        isTopUp ? transaction.kind.systemImage : (transaction.category?.systemImage ?? transaction.kind.systemImage)
    }

    private var euroAmount: Double {
        transaction.euros ?? (transaction.pearls * eurosPerPearl)
    }

    var body: some View {
        NavigationStack {
            List {
                header
                detailsSection
                deleteSection
            }
            .listStyle(.insetGrouped)
            .navigationTitle(String(localized: "Détail"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Fermer")) { dismiss() }
                }
            }
            .confirmationDialog(
                String(localized: "Supprimer cette opération ?"),
                isPresented: $isConfirmingDelete,
                titleVisibility: .visible
            ) {
                Button(String(localized: "Supprimer"), role: .destructive) {
                    store.delete(transaction)
                    dismiss()
                }
                Button(String(localized: "Annuler"), role: .cancel) {}
            }
        }
    }

    // MARK: - Sections

    private var header: some View {
        Section {
            VStack(spacing: 12) {
                Image(systemName: iconName)
                    .font(.title)
                    .foregroundStyle(iconColor)
                    .frame(width: 64, height: 64)
                    .background(iconColor.opacity(0.12), in: Circle())

                Text(transaction.label.isEmpty ? transaction.kind.localizedTitle : transaction.label)
                    .font(.tpMetricValue)
                    .multilineTextAlignment(.center)

                Text(verbatim: Formatting.signedPearls(transaction.pearls, credit: isTopUp))
                    .font(.tpHeroMetric)
                    .foregroundStyle(isTopUp ? .green : .primary)
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)

                Text(euroLabel)
                    .font(.tpMetadata)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .listRowBackground(Color.clear)
        }
    }

    private var euroLabel: String {
        isTopUp
            ? "\(Formatting.euros(euroAmount)) \(String(localized: "payés"))"
            : "≈ \(Formatting.euros(euroAmount)) \(String(localized: "au taux courant"))"
    }

    private var detailsSection: some View {
        Section {
            detailRow(String(localized: "Type"), transaction.kind.localizedTitle)
            if let category = transaction.category {
                HStack {
                    Text("Catégorie")
                    Spacer()
                    Label(category.localizedTitle, systemImage: category.systemImage)
                        .foregroundStyle(category.color)
                }
            }
            if let place = transaction.place, !place.isEmpty {
                detailRow(String(localized: "Lieu"), place)
            }
            detailRow(String(localized: "Date"), Formatting.fullDateTime(transaction.date))
            detailRow(String(localized: "Perles"), Formatting.pearls(transaction.pearls))
            detailRow(
                isTopUp ? String(localized: "Euros payés") : String(localized: "Équivalent euro"),
                Formatting.euros(euroAmount)
            )
            detailRow(
                String(localized: "Source"),
                transaction.isImported ? String(localized: "Bracelet WeezPay") : String(localized: "Saisie manuelle")
            )
        }
    }

    private func detailRow(_ title: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer(minLength: 12)
            Text(value)
                .multilineTextAlignment(.trailing)
        }
    }

    private var deleteSection: some View {
        Section {
            Button(role: .destructive) {
                isConfirmingDelete = true
            } label: {
                Label(String(localized: "Supprimer l'opération"), systemImage: "trash")
                    .frame(maxWidth: .infinity)
            }
        }
    }
}
