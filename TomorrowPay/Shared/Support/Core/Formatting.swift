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
