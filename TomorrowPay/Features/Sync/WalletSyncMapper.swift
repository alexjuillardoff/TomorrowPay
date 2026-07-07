import Foundation

/// Constantes de la synchro bracelet Tomorrowland.
///
/// Le wallet cashless est géré par **Weezevent WeezPay** (`api.nemopay.net`) ;
/// on n'attaque pas l'API directement : un `WKWebView` charge la page bracelets
/// et un hook capte au vol la réponse `/history` déjà émise par la page (cf.
/// `WalletSyncWebView`). L'org / le widget WeezPay changent à chaque édition —
/// on ne les code donc pas en dur, on filtre juste les URL contenant ces motifs.
enum WeezPay {
    /// Page d'entrée où l'utilisateur se connecte et qui déclenche le chargement
    /// du widget WeezPay (et donc l'appel `/history`).
    static let walletPageURL = URL(string: "https://my.tomorrowland.com/bracelets")

    /// Une URL captée est-elle l'historique des transactions ?
    static func isHistory(_ url: String) -> Bool {
        url.contains("api.nemopay.net") && url.contains("/history")
    }
}

/// Une ligne de l'historique WeezPay (`GET …/history`). Montant en centièmes.
struct WeezPayHistoryItem: Decodable {
    let id: Int
    let date: Date
    let type: String
    let topupType: String?
    let amount: Int
    let currencyGroup: Int?
    let decimalPlaces: Int?

    enum CodingKeys: String, CodingKey {
        case id, date, type, amount
        case topupType = "topup_type"
        case currencyGroup = "currency_group"
        case decimalPlaces = "decimal_places"
    }
}

/// Décode l'historique WeezPay et le mappe vers nos `Transaction`.
enum WalletSyncMapper {
    /// Décodeur tolérant aux dates ISO8601 avec ou sans fraction de seconde.
    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        let withFraction = ISO8601DateFormatter()
        withFraction.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let plain = ISO8601DateFormatter()
        plain.formatOptions = [.withInternetDateTime]
        decoder.dateDecodingStrategy = .custom { d in
            let raw = try d.singleValueContainer().decode(String.self)
            if let date = withFraction.date(from: raw) ?? plain.date(from: raw) {
                return date
            }
            throw DecodingError.dataCorrupted(
                .init(codingPath: d.codingPath, debugDescription: "Date ISO8601 invalide : \(raw)")
            )
        }
        return decoder
    }()

    static func decodeHistory(_ data: Data) throws -> [WeezPayHistoryItem] {
        try decoder.decode([WeezPayHistoryItem].self, from: data)
    }

    /// Convertit l'historique en opérations TomorrowPay.
    /// - Les recharges « Incentive » (Perles bonus) sont considérées gratuites (0 €).
    /// - Les autres recharges reçoivent une valeur euro estimée au taux courant.
    /// - Tout ce qui n'est pas une recharge est traité comme un achat.
    static func transactions(from items: [WeezPayHistoryItem], eurosPerPearl: Double) -> [Transaction] {
        items.map { item in
            let places = item.decimalPlaces ?? 2
            let pearls = Double(item.amount) / pow(10, Double(places))
            let externalId = "weezpay:\(item.id)"

            if item.type.lowercased() == "topup" {
                let isBonus = item.topupType?.lowercased().contains("incentive") ?? false
                return Transaction(
                    date: item.date,
                    kind: .topUp,
                    pearls: pearls,
                    euros: isBonus ? 0 : pearls * eurosPerPearl,
                    label: item.topupType ?? String(localized: "Recharge"),
                    externalId: externalId
                )
            } else {
                return Transaction(
                    date: item.date,
                    kind: .purchase,
                    pearls: pearls,
                    euros: nil,
                    label: item.topupType ?? String(localized: "Achat"),
                    externalId: externalId
                )
            }
        }
    }
}
