import SwiftUI

/// Onglets principaux de l'application.
enum AppTab: String, CaseIterable, Identifiable {
    case converter
    case ledger
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .converter: return String(localized: "Convertir")
        case .ledger:    return String(localized: "Solde")
        case .settings:  return String(localized: "Réglages")
        }
    }

    var systemImage: String {
        switch self {
        case .converter: return "arrow.left.arrow.right"
        case .ledger:    return "chart.line.uptrend.xyaxis"
        case .settings:  return "gearshape"
        }
    }
}
