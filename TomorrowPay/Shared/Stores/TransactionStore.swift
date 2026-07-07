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

    /// Fusionne des opérations importées (ex. synchro bracelet) en ignorant
    /// celles déjà présentes (même `externalId`). Renvoie le nombre réellement
    /// ajouté. Les opérations sans `externalId` sont toujours ajoutées.
    @discardableResult
    func merge(_ imported: [Transaction]) -> Int {
        let knownExternalIds = Set(transactions.compactMap { $0.externalId })
        let fresh = imported.filter { candidate in
            guard let externalId = candidate.externalId else { return true }
            return !knownExternalIds.contains(externalId)
        }
        guard !fresh.isEmpty else { return 0 }
        transactions.append(contentsOf: fresh)
        persist()
        return fresh.count
    }

    private func persist() {
        UserDefaultsCodec.saveJSON(transactions, key: Self.storageKey)
        Log.debug("[TransactionStore] count=\(transactions.count)")
    }
}
