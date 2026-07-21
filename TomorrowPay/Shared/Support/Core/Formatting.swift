import Foundation

/// Formatage centralisé des montants (euros / Perles) et des dates, pour un
/// rendu cohérent dans toute l'app.
enum Formatting {
    /// Montant en euros, ex. « 42,50 € ». Locale courante.
    static func euros(_ value: Double) -> String {
        value.formatted(.currency(code: "EUR"))
    }

    /// Montant en Perles, ex. « 28 Perles » / « 1 Perle ». Sans décimale si entier.
    static func pearls(_ value: Double) -> String {
        let rounded = (value * 100).rounded() / 100
        let number = rounded.formatted(.number.precision(.fractionLength(0...2)))
        let unit = abs(rounded) < 1.000_001 && abs(rounded) > 0.999_999
            ? String(localized: "Perle")
            : String(localized: "Perles")
        return "\(number) \(unit)"
    }

    /// Nombre de Perles seul (sans unité), pour les axes de graphique.
    static func pearlsValue(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(0...1)))
    }

    /// Date courte relative pour une ligne de carnet, ex. « 6 juil. 14:32 ».
    static func shortDateTime(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.abbreviated).hour().minute())
    }

    /// Heure seule, ex. « 14:32 ».
    static func time(_ date: Date) -> String {
        date.formatted(.dateTime.hour().minute())
    }

    /// En-tête de section jour : « Aujourd'hui », « Hier », sinon « mardi 20 juillet ».
    static func sectionDay(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return String(localized: "Aujourd'hui") }
        if calendar.isDateInYesterday(date) { return String(localized: "Hier") }
        return date.formatted(.dateTime.weekday(.wide).day().month(.wide))
    }

    /// Date + heure complètes pour une fiche détail, ex. « mardi 20 juillet 2026 à 14:32 ».
    static func fullDateTime(_ date: Date) -> String {
        date.formatted(.dateTime.weekday(.wide).day().month(.wide).year().hour().minute())
    }

    /// Perles signées, ex. « +10 Perles » / « −4,5 Perles ».
    static func signedPearls(_ value: Double, credit: Bool) -> String {
        "\(credit ? "+" : "−")\(pearls(abs(value)))"
    }

    /// Taux de conversion lisible, ex. « 1 Perle = 1,50 € ».
    static func rate(_ eurosPerPearl: Double) -> String {
        "\(String(localized: "1 Perle")) = \(euros(eurosPerPearl))"
    }

    /// Parse une saisie décimale tolérante à la virgule et aux espaces.
    static func parseDecimal(_ text: String) -> Double? {
        let trimmed = text
            .replacingOccurrences(of: " ", with: "")
            .replacingOccurrences(of: ",", with: ".")
        guard !trimmed.isEmpty else { return nil }
        return Double(trimmed)
    }
}
