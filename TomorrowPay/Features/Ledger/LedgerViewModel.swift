import Foundation

/// Un point de la courbe d'évolution du solde en Perles.
struct BalancePoint: Identifiable {
    let id = UUID()
    let date: Date
    let balance: Double
}

/// Dérive toutes les grandeurs affichées dans l'onglet Solde à partir du carnet
/// (`TransactionStore`) et du taux courant (`ConversionRateStore`).
///
/// Value type recalculé dans le corps de la vue : reste réactif aux stores
/// injectés via l'environnement, tout en gardant la logique hors des vues.
struct LedgerViewModel {
    let transactions: [Transaction]
    let eurosPerPearl: Double

    init(transactions: [Transaction], eurosPerPearl: Double) {
        self.transactions = transactions
        self.eurosPerPearl = eurosPerPearl
    }

    // MARK: - Grandeurs dérivées

    /// Solde courant en Perles = Σ recharges − Σ achats.
    var balancePearls: Double {
        transactions.reduce(0) { total, tx in
            switch tx.kind {
            case .topUp:    return total + tx.pearls
            case .purchase: return total - tx.pearls
            }
        }
    }

    /// Valeur en euros du solde restant (Perles non encore dépensées).
    var remainingValueEuros: Double {
        balancePearls * eurosPerPearl
    }

    /// Euros réellement payés pour recharger (budget réel dépensé).
    var eurosRecharged: Double {
        transactions
            .filter { $0.kind == .topUp }
            .reduce(0) { $0 + ($1.euros ?? 0) }
    }

    /// Total des Perles réellement consommées en achats.
    var pearlsSpent: Double {
        transactions
            .filter { $0.kind == .purchase }
            .reduce(0) { $0 + $1.pearls }
    }

    /// Équivalent en euros des Perles consommées, au taux courant.
    var eurosConsumed: Double {
        pearlsSpent * eurosPerPearl
    }

    /// Opérations triées de la plus récente à la plus ancienne (pour la liste).
    var orderedTransactions: [Transaction] {
        transactions.sorted { $0.date > $1.date }
    }

    /// Points du graphique : solde cumulé après chaque opération, du plus
    /// ancien au plus récent.
    var balancePoints: [BalancePoint] {
        let chronological = transactions.sorted { $0.date < $1.date }
        var running = 0.0
        return chronological.map { tx in
            switch tx.kind {
            case .topUp:    running += tx.pearls
            case .purchase: running -= tx.pearls
            }
            return BalancePoint(date: tx.date, balance: running)
        }
    }

    var isEmpty: Bool { transactions.isEmpty }
}
