import Foundation

/// Un point de la courbe d'évolution du solde en Perles.
struct BalancePoint: Identifiable {
    let id = UUID()
    let date: Date
    let balance: Double
}

/// Filtre actif de la liste des opérations (chips au-dessus du carnet).
enum LedgerFilter: Hashable {
    case all
    case topUps
    case category(TransactionCategory)
}

/// Un groupe d'opérations d'une même journée, avec son solde net.
struct DaySection: Identifiable {
    let date: Date
    let title: String
    let transactions: [Transaction]
    /// Variation nette de Perles sur la journée (recharges − achats).
    let netPearls: Double

    var id: Date { date }
}

/// Total dépensé pour une catégorie donnée.
struct CategorySpending: Identifiable {
    let category: TransactionCategory
    let pearls: Double
    let euros: Double
    let count: Int

    var id: String { category.rawValue }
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

    var operationCount: Int { transactions.count }

    // MARK: - Filtrage & recherche

    private func matches(_ tx: Transaction, filter: LedgerFilter, search: String) -> Bool {
        switch filter {
        case .all:
            break
        case .topUps:
            if tx.kind != .topUp { return false }
        case .category(let category):
            if tx.kind != .purchase || (tx.category ?? .other) != category { return false }
        }
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !query.isEmpty else { return true }
        let haystack = [tx.label, tx.place, tx.category?.localizedTitle, tx.kind.localizedTitle]
            .compactMap { $0 }
            .joined(separator: " ")
            .lowercased()
        return haystack.contains(query)
    }

    /// Opérations filtrées et regroupées par jour (récent → ancien).
    func daySections(filter: LedgerFilter, search: String) -> [DaySection] {
        let calendar = Calendar.current
        let filtered = orderedTransactions.filter { matches($0, filter: filter, search: search) }

        var order: [Date] = []
        var buckets: [Date: [Transaction]] = [:]
        for tx in filtered {
            let day = calendar.startOfDay(for: tx.date)
            if buckets[day] == nil {
                buckets[day] = []
                order.append(day)
            }
            buckets[day]?.append(tx)
        }

        return order.map { day in
            let txs = buckets[day] ?? []
            let net = txs.reduce(0.0) { $0 + ($1.kind == .topUp ? $1.pearls : -$1.pearls) }
            return DaySection(date: day, title: Formatting.sectionDay(day), transactions: txs, netPearls: net)
        }
    }

    // MARK: - Répartition des dépenses

    /// Dépenses agrégées par catégorie, de la plus grosse à la plus petite.
    var spendingByCategory: [CategorySpending] {
        var totals: [TransactionCategory: (pearls: Double, count: Int)] = [:]
        for tx in transactions where tx.kind == .purchase {
            let category = tx.category ?? .other
            let current = totals[category] ?? (0, 0)
            totals[category] = (current.pearls + tx.pearls, current.count + 1)
        }
        return totals
            .map { CategorySpending(category: $0.key, pearls: $0.value.pearls,
                                    euros: $0.value.pearls * eurosPerPearl, count: $0.value.count) }
            .sorted { $0.pearls > $1.pearls }
    }

    /// Plus grosse dépense catégorielle (pour dimensionner les barres).
    var maxCategoryPearls: Double {
        spendingByCategory.map(\.pearls).max() ?? 0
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
