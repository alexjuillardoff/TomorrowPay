import SwiftUI

/// Helpers typographiques basés sur les semantic fonts SwiftUI : scalent avec
/// Dynamic Type. À préférer aux `.font(.system(size:))` qui gèlent la typo.
/// Repris du système RideXplorers (préfixe `tp`).
extension Font {
    /// Grand chiffre hero (solde principal). Scale via `.largeTitle`.
    static let tpHeroMetric: Font = .largeTitle.weight(.heavy).monospacedDigit()

    /// Métrique secondaire en gros. Scale via `.title`.
    static let tpMetricLarge: Font = .title.weight(.bold).monospacedDigit()

    /// Valeur principale d'une cellule de stat. Scale via `.title3`.
    static let tpMetricValue: Font = .title3.weight(.bold).monospacedDigit()

    /// Libellé micro en majuscules. Scale via `.caption2`.
    static let tpMetricLabel: Font = .caption2.weight(.semibold)

    /// Sous-titre / contexte sous une valeur. Scale via `.caption2`.
    static let tpMetricSubtitle: Font = .caption2

    /// Texte de badge / capsule / pill. Scale via `.caption`.
    static let tpBadgeLabel: Font = .caption.weight(.semibold)

    /// Métadonnée secondaire (date, sous-titre de row). Scale via `.caption`.
    static let tpMetadata: Font = .caption.weight(.medium)
}
