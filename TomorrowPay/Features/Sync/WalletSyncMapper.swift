import Foundation

/// Constantes de la synchro bracelet Tomorrowland.
///
/// Le wallet cashless est géré par **Weezevent WeezPay** (`api.nemopay.net`) ;
/// on n'attaque pas l'API directement : un `WKWebView` charge la page bracelets
/// et un hook capte au vol la réponse `/history` déjà émise par la page, puis
/// rejoue la pagination avec ses propres en-têtes (cf. `WalletSyncWebView`).
/// L'org / le widget WeezPay changent à chaque édition — on ne les code pas en
/// dur, on filtre juste les URL par motifs.
enum WeezPay {
    /// Page d'entrée où l'utilisateur se connecte et qui déclenche le chargement
    /// du widget WeezPay (et donc les appels `/history`).
    static let walletPageURL = URL(string: "https://my.tomorrowland.com/bracelets")

    /// Une URL captée est-elle l'historique des transactions ?
    static func isHistory(_ url: String) -> Bool {
        url.contains("api.nemopay.net") && url.contains("/history")
    }

    /// Une URL captée est-elle la config du widget (contient le taux de change) ?
    /// Forme : `…/widgets/<uuid>` sans segment supplémentaire.
    static func isWidgetConfig(_ url: String) -> Bool {
        guard url.contains("api.nemopay.net"), let range = url.range(of: "/widgets/") else { return false }
        let tail = url[range.upperBound...].split(separator: "?").first ?? ""
        return !tail.isEmpty && !tail.contains("/")
    }
}

/// Décode l'historique WeezPay et le mappe vers nos `Transaction`.
///
/// **Robustesse volontaire** : on lit le JSON en dictionnaires libres plutôt
/// qu'avec un `Decodable` strict — la forme WeezPay varie d'une édition à l'autre.
/// Deux formes d'opération coexistent dans `/history` :
///  - **recharge** (`type:"topup"`, plat) : `amount` = Perles créditées (× centièmes),
///    `topup_type` = `"Incentive"` (bonus gratuit) ou autre (recharge payée) ;
///  - **transaction** (`type:"transaction"`, imbriqué) : le net en Perles est dans
///    `totals[]` (symbole `"P"`) — négatif = dépense, positif = remboursement.
enum WalletSyncMapper {
    /// Erreur remontée quand aucun tableau d'opérations n'a pu être localisé.
    struct UnreadableHistory: Error {}

    /// Clés d'enveloppe usuelles où WeezPay pourrait nicher le tableau.
    private static let envelopeKeys = ["data", "history", "items", "results", "transactions", "rows", "list"]

    /// Décode le corps `/history` en tableau de dictionnaires bruts.
    static func decodeHistory(_ data: Data) throws -> [[String: Any]] {
        let root = try JSONSerialization.jsonObject(with: data, options: [.fragmentsAllowed])
        guard let items = locateItems(in: root) else { throw UnreadableHistory() }
        return items
    }

    /// Convertit l'historique brut en opérations TomorrowPay.
    static func transactions(from items: [[String: Any]], eurosPerPearl: Double) -> [Transaction] {
        items.compactMap { transaction(from: $0, eurosPerPearl: eurosPerPearl) }
    }

    /// Extrait le taux euros/Perle de la config du widget
    /// (`exchange_rate: { numerator, denominator }`). `nil` si absent.
    static func eurosPerPearl(fromWidgetConfig data: Data) -> Double? {
        guard
            let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let exchange = root["exchange_rate"] as? [String: Any],
            let numerator = double(from: exchange["numerator"]),
            let denominator = double(from: exchange["denominator"]),
            denominator != 0
        else { return nil }
        let rate = numerator / denominator
        return rate.isFinite && rate > 0 ? rate : nil
    }

    // MARK: - Mapping d'une opération

    private static func transaction(from dict: [String: Any], eurosPerPearl: Double) -> Transaction? {
        guard let date = date(from: firstValue(dict, "date", "created", "datetime", "created_at")) else {
            return nil
        }
        let identifier = string(from: firstValue(dict, "id", "uuid", "transaction_id"))
            ?? "\(Int(date.timeIntervalSince1970))"
        let externalId = "weezpay:\(identifier)"
        let type = string(from: firstValue(dict, "type"))?.lowercased() ?? ""

        // --- Recharge (structure plate) ---
        if type == "topup" {
            let places = int(from: dict["decimal_places"]) ?? 2
            let pearls = abs(double(from: dict["amount"]) ?? 0) / pow(10, Double(places))
            guard pearls > 0 else { return nil }
            let isBonus = string(from: dict["topup_type"])?.lowercased().contains("incentive") ?? false
            return Transaction(
                date: date,
                kind: .topUp,
                pearls: pearls,
                euros: isBonus ? 0 : pearls * eurosPerPearl,
                label: isBonus ? String(localized: "Bonus Perles") : String(localized: "Recharge"),
                externalId: externalId
            )
        }

        // --- Transaction (achat ou remboursement, structure imbriquée) ---
        let (signedAmount, places) = pearlTotal(from: dict)
        let pearls = abs(signedAmount) / pow(10, Double(places))
        guard pearls > 0 else { return nil }

        if signedAmount < 0 {
            // Dépense : euros dérivés du taux (pas fournis par l'API), donc `nil`.
            // Titre = article acheté (plus parlant) ; lieu = point de vente.
            let location = string(from: firstValue(dict, "location_name", "fundation_name"))
            let item = rowItemLabel(dict)
            let label = item ?? location ?? String(localized: "Achat")
            return Transaction(
                date: date, kind: .purchase, pearls: pearls, euros: nil, label: label,
                place: location, category: category(item: item, location: location), externalId: externalId
            )
        } else {
            // Remboursement / crédit : Perles rendues, aucun impact budget euros.
            return Transaction(
                date: date, kind: .topUp, pearls: pearls, euros: 0,
                label: String(localized: "Remboursement"), externalId: externalId
            )
        }
    }

    /// Net en Perles d'une transaction : entrée `totals[]` de symbole `"P"`.
    /// Repli : somme des `rows[].payments[].amount`.
    private static func pearlTotal(from dict: [String: Any]) -> (amount: Double, decimalPlaces: Int) {
        if let totals = dict["totals"] as? [[String: Any]], !totals.isEmpty {
            let perle = totals.first { (string(from: $0["symbol"]) ?? "").uppercased() == "P" } ?? totals[0]
            let amount = double(from: perle["amount"]) ?? 0
            let places = int(from: perle["decimal_places"]) ?? 2
            return (amount, places)
        }
        // Repli : additionne les paiements des lignes.
        if let rows = dict["rows"] as? [[String: Any]] {
            var sum = 0.0
            var places = 2
            for row in rows {
                guard let payments = row["payments"] as? [[String: Any]] else { continue }
                for payment in payments {
                    sum += double(from: payment["amount"]) ?? 0
                    places = int(from: payment["decimal_places"]) ?? places
                }
            }
            return (sum, places)
        }
        return (0, 2)
    }

    private static let merchKeywords = [
        "merch", "shop", "store", "boutique", "tshirt", "t-shirt", "shirt", "hoodie", "sweater",
        "cap ", "hat", "beanie", "poster", "souvenir", "gadget", "keychain", "sticker", "pin ",
        "official store", "clothing", "textile", "accessor"]
    private static let foodKeywords = [
        "burger", "curry", "pancake", "pizza", "margherita", "fries", "frites", "snack", "breakf",
        "kitchen", "meal", "chicken", "poulet", "fish", "pasta", "pâtes", "pates", "noodle",
        "waffle", "gaufre", "kebab", "taco", "burrito", "nacho", "hotdog", "hot dog", "sandwich",
        "salad", "salade", "dessert", "ice cream", "icecream", "glace", "crepe", "crêpe", "cheese",
        "bbq", "grill", "ramen", "sushi", "wrap", "bowl", "soup", "soupe", "masala", "doupa",
        "food", "eat", "resto", "bakery", "boulang", "pastr", "hummus", "falafel", "dumpling",
        "poke", "loempia"]
    private static let drinkKeywords = [
        "bar", "beer", "bière", "biere", "jupiler", "stella", "duvel", "leffe", "cocktail",
        "coffee", "café", "cafe", "espresso", "latte", "cappu", "smoothie", "drink", "boisson",
        "wine", "vin ", "cava", "soda", "cola", "coca", "fanta", "sprite", "water", "eau", "juice",
        "jus", "tea", "thé", "spritz", "gin", "vodka", "rum", "whisky", "champagne", "prosecco",
        "lemonade", "limonade", "milkshake", "shake", "energy", "redbull", "red bull", "mojito",
        "aperol"]

    /// Devine la catégorie d'un achat. On classe **d'abord sur l'article** (plus
    /// fiable : « Red Bull » ou « Still Water » restent des boissons même dans une
    /// zone food), puis en repli sur le **point de vente**. Défaut : `.other`.
    /// Exposé pour la rétro-catégorisation des opérations déjà importées
    /// (`TransactionStore.backfillCategories`).
    static func category(item: String?, location: String?) -> TransactionCategory {
        classify(item) ?? classify(location) ?? .other
    }

    private static func classify(_ text: String?) -> TransactionCategory? {
        guard let text = text?.lowercased(), !text.isEmpty else { return nil }
        func has(_ keywords: [String]) -> Bool { keywords.contains { text.contains($0) } }
        if has(merchKeywords) { return .merch }
        if has(foodKeywords)  { return .food }
        if has(drinkKeywords) { return .drink }
        return nil
    }

    /// Libellé de repli : nom du premier article des lignes.
    private static func rowItemLabel(_ dict: [String: Any]) -> String? {
        guard let rows = dict["rows"] as? [[String: Any]] else { return nil }
        for row in rows {
            if let item = string(from: row["item"]) { return item }
        }
        return nil
    }

    // MARK: - Localisation du tableau d'items

    private static func locateItems(in object: Any) -> [[String: Any]]? {
        if let array = object as? [[String: Any]] { return array }
        if let array = object as? [Any] {
            let dicts = array.compactMap { $0 as? [String: Any] }
            if !dicts.isEmpty { return dicts }
        }
        if let dict = object as? [String: Any] {
            for key in envelopeKeys {
                if let value = dict[key], let found = locateItems(in: value) { return found }
            }
            for value in dict.values {
                if let found = locateItems(in: value) { return found }
            }
        }
        return nil
    }

    // MARK: - Extraction défensive

    private static func firstValue(_ dict: [String: Any], _ keys: String...) -> Any? {
        for key in keys {
            if let value = dict[key], !(value is NSNull) { return value }
        }
        return nil
    }

    private static func string(from value: Any?) -> String? {
        switch value {
        case let s as String:
            let trimmed = s.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        case let n as NSNumber:
            return n.stringValue
        default:
            return nil
        }
    }

    private static func double(from value: Any?) -> Double? {
        switch value {
        case let n as NSNumber: return n.doubleValue
        case let s as String:   return Double(s.trimmingCharacters(in: .whitespaces)) ?? Formatting.parseDecimal(s)
        default:                return nil
        }
    }

    private static func int(from value: Any?) -> Int? {
        switch value {
        case let n as NSNumber: return n.intValue
        case let s as String:   return Int(s.trimmingCharacters(in: .whitespaces))
        default:                return nil
        }
    }

    // MARK: - Dates

    private static let iso8601: [ISO8601DateFormatter] = {
        let withFraction = ISO8601DateFormatter()
        withFraction.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let plain = ISO8601DateFormatter()
        plain.formatOptions = [.withInternetDateTime]
        return [withFraction, plain]
    }()

    private static let fallbackFormatters: [DateFormatter] = {
        ["yyyy-MM-dd'T'HH:mm:ss", "yyyy-MM-dd HH:mm:ss", "yyyy-MM-dd"].map { pattern in
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.timeZone = TimeZone(identifier: "Europe/Brussels")
            formatter.dateFormat = pattern
            return formatter
        }
    }()

    /// Parse une date ISO8601 (fraction à N chiffres + `Z`/offset gérés), un
    /// format naïf, ou un timestamp Unix (secondes ou millisecondes).
    private static func date(from value: Any?) -> Date? {
        switch value {
        case let n as NSNumber:
            let raw = n.doubleValue
            guard raw > 0 else { return nil }
            let seconds = raw > 100_000_000_000 ? raw / 1000 : raw
            return Date(timeIntervalSince1970: seconds)
        case let s as String:
            let raw = s.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !raw.isEmpty else { return nil }
            for formatter in iso8601 {
                if let date = formatter.date(from: raw) { return date }
            }
            // Fraction à 6 chiffres non gérée par certains parseurs : on la retire.
            let noFraction = stripFractionalSeconds(raw)
            if noFraction != raw {
                for formatter in iso8601 where formatter.date(from: noFraction) != nil {
                    return formatter.date(from: noFraction)
                }
            }
            for formatter in fallbackFormatters {
                if let date = formatter.date(from: raw) { return date }
            }
            if let epoch = Double(raw) { return date(from: NSNumber(value: epoch)) }
            return nil
        default:
            return nil
        }
    }

    /// Retire `.NNNNNN` en conservant le suffixe de fuseau (`Z` ou `+hh:mm`).
    private static func stripFractionalSeconds(_ s: String) -> String {
        guard let dot = s.firstIndex(of: ".") else { return s }
        var end = s.index(after: dot)
        while end < s.endIndex, s[end].isNumber { end = s.index(after: end) }
        return String(s[..<dot]) + String(s[end...])
    }
}
