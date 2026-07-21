import SwiftUI

/// Nature d'une opération enregistrée dans le carnet.
/// - `.topUp` : recharge (on paie des euros pour créditer des Perles).
/// - `.purchase` : achat (on dépense des Perles sur le festival).
enum TransactionKind: String, Codable, CaseIterable, Identifiable {
    case topUp
    case purchase

    var id: String { rawValue }

    var localizedTitle: String {
        switch self {
        case .topUp:    return String(localized: "Recharge")
        case .purchase: return String(localized: "Achat")
        }
    }

    var systemImage: String {
        switch self {
        case .topUp:    return "plus.circle.fill"
        case .purchase: return "cart.fill"
        }
    }
}

/// Catégorie optionnelle d'un achat, pour classer les dépenses.
enum TransactionCategory: String, Codable, CaseIterable, Identifiable {
    case drink
    case food
    case merch
    case other

    var id: String { rawValue }

    var localizedTitle: String {
        switch self {
        case .drink: return String(localized: "Boisson")
        case .food:  return String(localized: "Nourriture")
        case .merch: return String(localized: "Merch")
        case .other: return String(localized: "Autre")
        }
    }

    var systemImage: String {
        switch self {
        case .drink: return "cup.and.saucer.fill"
        case .food:  return "fork.knife"
        case .merch: return "tshirt.fill"
        case .other: return "tag.fill"
        }
    }

    /// Couleur d'accent de la catégorie (couleurs système adaptatives).
    var color: Color {
        switch self {
        case .drink: return .blue
        case .food:  return .orange
        case .merch: return .purple
        case .other: return .gray
        }
    }
}

/// Une opération du carnet TomorrowPay. Modèle Codable persisté localement
/// via `TransactionStore`. Le solde et les dépenses en sont dérivés.
struct Transaction: Identifiable, Codable, Equatable {
    var id: UUID
    var date: Date
    var kind: TransactionKind
    /// Perles créditées (recharge) ou débitées (achat). Toujours positif.
    var pearls: Double
    /// Euros réellement payés — renseigné uniquement pour une recharge.
    /// Pour un achat, `nil` : l'équivalent euro se dérive du taux de conversion.
    var euros: Double?
    var label: String
    /// Point de vente / lieu de l'opération (ex. « TML F6.9 - Tomorrowland Burger »).
    /// Renseigné par la synchro bracelet ; `nil` pour une saisie manuelle.
    var place: String?
    var category: TransactionCategory?
    /// Identifiant d'origine si l'opération vient d'une source externe
    /// (ex. `"weezpay:664190"`). Sert à dédoublonner lors d'une re-synchro.
    /// `nil` pour une saisie manuelle.
    var externalId: String?

    init(
        id: UUID = UUID(),
        date: Date = Date(),
        kind: TransactionKind,
        pearls: Double,
        euros: Double? = nil,
        label: String,
        place: String? = nil,
        category: TransactionCategory? = nil,
        externalId: String? = nil
    ) {
        self.id = id
        self.date = date
        self.kind = kind
        self.pearls = pearls
        self.euros = euros
        self.label = label
        self.place = place
        self.category = category
        self.externalId = externalId
    }

    /// L'opération vient-elle de la synchro bracelet WeezPay ?
    var isImported: Bool { externalId?.hasPrefix("weezpay:") ?? false }
}
