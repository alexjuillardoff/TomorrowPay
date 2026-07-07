import Combine
import Foundation

/// Logique du convertisseur Perles ↔ Euros. Détient les deux champs texte et
/// synchronise l'un depuis l'autre au taux courant. La vue décide quel champ
/// est éditée (via `@FocusState`) pour éviter les boucles de mise à jour.
@MainActor
final class ConverterViewModel: ObservableObject {
    enum Field { case pearls, euros }

    @Published var pearlsText: String = ""
    @Published var eurosText: String = ""

    private let rate: ConversionRateStore

    init(rate: ConversionRateStore = .shared) {
        self.rate = rate
    }

    var eurosPerPearl: Double { rate.eurosPerPearl }

    /// Recalcule les euros à partir des Perles saisies.
    func syncEurosFromPearls() {
        guard let pearls = Self.parse(pearlsText) else {
            eurosText = ""
            return
        }
        eurosText = Self.format(rate.euros(forPearls: pearls))
    }

    /// Recalcule les Perles à partir des euros saisis.
    func syncPearlsFromEuros() {
        guard let euros = Self.parse(eurosText) else {
            pearlsText = ""
            return
        }
        pearlsText = Self.format(rate.pearls(forEuros: euros))
    }

    /// Ré-applique la conversion quand le taux change, en gardant le champ
    /// prioritaire comme source.
    func recompute(preferring field: Field) {
        switch field {
        case .pearls: syncEurosFromPearls()
        case .euros:  syncPearlsFromEuros()
        }
    }

    // MARK: - Helpers

    /// Parse une saisie tolérante à la virgule décimale et aux espaces.
    static func parse(_ text: String) -> Double? {
        Formatting.parseDecimal(text)
    }

    /// Formate un nombre avec 0 à 2 décimales, sans séparateur de milliers
    /// (pour rester éditable dans un champ texte).
    static func format(_ value: Double) -> String {
        let rounded = (value * 100).rounded() / 100
        return rounded.formatted(.number.grouping(.never).precision(.fractionLength(0...2)))
    }
}
