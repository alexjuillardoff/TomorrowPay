import SwiftUI

/// Ligne du carnet : icône colorée, libellé + date, et delta en Perles
/// (vert pour une recharge, rouge pour un achat) + équivalent euro.
struct TransactionRow: View {
    let transaction: Transaction
    let eurosPerPearl: Double

    private var isTopUp: Bool { transaction.kind == .topUp }

    private var accent: Color { isTopUp ? .green : .red }

    /// Montant euro pertinent : euros payés pour une recharge, équivalent
    /// consommé (au taux) pour un achat.
    private var euroAmount: Double {
        transaction.euros ?? (transaction.pearls * eurosPerPearl)
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: transaction.kind.systemImage)
                .font(.headline)
                .foregroundStyle(accent)
                .frame(width: 32, height: 32)
                .background(accent.opacity(0.12), in: Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(transaction.label.isEmpty ? transaction.kind.localizedTitle : transaction.label)
                    .font(.body)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text(Formatting.shortDateTime(transaction.date))
                    if let category = transaction.category {
                        Text("· \(category.localizedTitle)")
                    }
                }
                .font(.tpMetadata)
                .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 2) {
                Text(verbatim: "\(isTopUp ? "+" : "−")\(Formatting.pearls(transaction.pearls))")
                    .font(.tpMetricValue)
                    .foregroundStyle(accent)
                Text(Formatting.euros(euroAmount))
                    .font(.tpMetadata)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}
