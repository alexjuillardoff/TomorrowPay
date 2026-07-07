import Combine
import Foundation

/// Persiste le taux de conversion Perle → Euro, modifiable par l'utilisateur
/// dans les Réglages. Source unique de vérité pour le convertisseur et pour
/// l'équivalent euro des Perles consommées.
///
/// La valeur par défaut (1 Perle ≈ 1,50 €) est un placeholder : à ajuster
/// selon l'édition Tomorrowland via l'écran Réglages.
@MainActor
final class ConversionRateStore: ObservableObject {
    static let shared = ConversionRateStore()

    private static let storageKey = "tomorrowpay.euros_per_pearl"

    /// Valeur par défaut si aucune préférence n'est encore enregistrée.
    static let defaultRate: Double = 1.5

    /// Euros par Perle. Toujours strictement positif (clampé à la lecture/écriture).
    @Published var eurosPerPearl: Double {
        didSet {
            let sanitized = Self.sanitize(eurosPerPearl)
            if sanitized != eurosPerPearl {
                eurosPerPearl = sanitized // relance didSet une fois, puis stable
                return
            }
            guard oldValue != eurosPerPearl else { return }
            UserDefaultsCodec.saveJSON(eurosPerPearl, key: Self.storageKey)
            Log.debug("[ConversionRateStore] eurosPerPearl=\(eurosPerPearl)")
        }
    }

    private init() {
        let stored = UserDefaultsCodec.loadJSON(Double.self, key: Self.storageKey)
        self.eurosPerPearl = Self.sanitize(stored ?? Self.defaultRate)
    }

    // MARK: - Conversions

    /// Convertit un montant en Perles vers son équivalent en euros.
    func euros(forPearls pearls: Double) -> Double {
        pearls * eurosPerPearl
    }

    /// Convertit un montant en euros vers son équivalent en Perles.
    func pearls(forEuros euros: Double) -> Double {
        guard eurosPerPearl > 0 else { return 0 }
        return euros / eurosPerPearl
    }

    func reset() {
        eurosPerPearl = Self.defaultRate
    }

    /// Garantit un taux exploitable : fini et > 0.
    private static func sanitize(_ value: Double) -> Double {
        guard value.isFinite, value > 0 else { return defaultRate }
        return value
    }
}
