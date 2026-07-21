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
        backfillCategories()
    }

    /// Rétro-catégorise les achats sans catégorie (importés avant l'auto-catégo)
    /// à partir de leur libellé et de leur lieu déjà stockés. Ne touche pas aux
    /// opérations déjà catégorisées (respecte un choix manuel). Persiste si besoin.
    private func backfillCategories() {
        var changed = false
        transactions = transactions.map { tx in
            guard tx.kind == .purchase, tx.category == nil else { return tx }
            var updated = tx
            updated.category = WalletSyncMapper.category(item: tx.label, location: tx.place)
            changed = true
            return updated
        }
        if changed { persist() }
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

    /// Fusionne des opérations importées (ex. synchro bracelet). Une opération
    /// déjà présente (même `externalId`) est **mise à jour en place** (rafraîchit
    /// libellé, lieu, catégorie, euros estimés) en conservant son `id` local ;
    /// une nouvelle est ajoutée. Renvoie le nombre **réellement ajouté**.
    /// Les opérations sans `externalId` sont toujours ajoutées.
    @discardableResult
    func merge(_ imported: [Transaction]) -> Int {
        var indexByExternalId: [String: Int] = [:]
        for (index, tx) in transactions.enumerated() {
            if let externalId = tx.externalId { indexByExternalId[externalId] = index }
        }

        var added = 0
        for candidate in imported {
            if let externalId = candidate.externalId, let index = indexByExternalId[externalId] {
                var refreshed = candidate
                refreshed.id = transactions[index].id // conserve l'identité locale
                transactions[index] = refreshed
            } else {
                transactions.append(candidate)
                if let externalId = candidate.externalId {
                    indexByExternalId[externalId] = transactions.count - 1
                }
                added += 1
            }
        }
        persist()
        return added
    }

    private func persist() {
        UserDefaultsCodec.saveJSON(transactions, key: Self.storageKey)
        Log.debug("[TransactionStore] count=\(transactions.count)")
    }
}
