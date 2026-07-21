import SwiftUI

/// Ligne du carnet façon app bancaire : pastille catégorielle, intitulé complet
/// (non tronqué) + lieu/heure, et delta en Perles (vert recharge / rouge achat)
/// avec l'équivalent euro.
struct TransactionRow: View {
    let transaction: Transaction
    let eurosPerPearl: Double

    private var isTopUp: Bool { transaction.kind == .topUp }
    private var amountColor: Color { isTopUp ? .green : .primary }

    /// Couleur de la pastille : verte pour une recharge, couleur de la catégorie
    /// pour un achat.
    private var iconColor: Color {
        isTopUp ? .green : (transaction.category?.color ?? .accentColor)
    }

    private var iconName: String {
        isTopUp ? transaction.kind.systemImage : (transaction.category?.systemImage ?? transaction.kind.systemImage)
    }

    /// Montant euro pertinent : euros payés (recharge) ou équivalent au taux (achat).
    private var euroAmount: Double {
        transaction.euros ?? (transaction.pearls * eurosPerPearl)
    }

    private var subtitle: String {
        let time = Formatting.time(transaction.date)
        if let place = transaction.place, !place.isEmpty {
            return "\(place) · \(time)"
        }
        return time
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: iconName)
                .font(.headline)
                .foregroundStyle(iconColor)
                .frame(width: 38, height: 38)
                .background(iconColor.opacity(0.12), in: Circle())

            VStack(alignment: .leading, spacing: 3) {
                Text(transaction.label.isEmpty ? transaction.kind.localizedTitle : transaction.label)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
                Text(subtitle)
                    .font(.tpMetadata)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 3) {
                Text(verbatim: Formatting.signedPearls(transaction.pearls, credit: isTopUp))
                    .font(.tpMetricValue)
                    .foregroundStyle(amountColor)
                    .lineLimit(1)
                Text(Formatting.euros(euroAmount))
                    .font(.tpMetadata)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}
