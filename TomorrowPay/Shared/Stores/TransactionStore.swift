import Combine
import Foundation

/// Persiste le carnet des opérations (recharges + achats) en local via
/// `UserDefaultsCodec`. Le `LedgerViewModel` en dérive solde, dépenses et
/// points de graphique. Décodage tolérant : repart d'un carnet vide si le
/// schéma est incompatible.
@MainActor
final class TransactionStore: ObservableObject {
    static let shared = TransactionStore()

    private static let storageKey = "tomorrowpay.transactions"

    /// Toutes les opérations, non triées (le tri se fait à l'affichage).
    @Published private(set) var transactions: [Transaction]

    private init() {
        self.transactions = UserDefaultsCodec.loadJSON([Transaction].self, key: Self.storageKey) ?? []
    }

    // MARK: - Mutations

    func add(_ transaction: Transaction) {
        transactions.append(transaction)
        persist()
    }

    func delete(_ transaction: Transaction) {
        transactions.removeAll { $0.id == transaction.id }
        persist()
    }

    func delete(at offsets: IndexSet, in ordered: [Transaction]) {
        let ids = offsets.map { ordered[$0].id }
        transactions.removeAll { ids.contains($0.id) }
        persist()
    }

    func removeAll() {
        transactions.removeAll()
        persist()
    }

    private func persist() {
        UserDefaultsCodec.saveJSON(transactions, key: Self.storageKey)
        Log.debug("[TransactionStore] count=\(transactions.count)")
    }
}
