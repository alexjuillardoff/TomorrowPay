import Combine
import Foundation
import SwiftUI
import UIKit

/// Sélection de la couleur d'accentuation : soit l'un des presets (couleurs
/// système adaptatives clair/sombre), soit une couleur libre RGB.
enum AccentColorSelection: Codable, Equatable {
    case preset(Int)
    case custom(red: Double, green: Double, blue: Double)
}

/// Persiste la couleur d'accentuation. Appliquée via `UIWindow.tintColor`
/// (l'asset AccentColor étant vide, `Color.accentColor` suit ce tint) et via
/// `.tint(store.color)` posé sur `ContentView`. Version allégée de RideXplorers.
@MainActor
final class AccentColorPreferenceStore: ObservableObject {
    static let shared = AccentColorPreferenceStore()

    /// Presets affichés dans les Réglages. Couleurs système adaptatives.
    static let presets: [Color] = [
        .blue, .red, .orange, .yellow, .green,
        .mint, .teal, .indigo, .purple, .pink,
    ]

    private static let storageKey = "tomorrowpay.accent_color_selection"

    @Published var selection: AccentColorSelection {
        didSet {
            guard oldValue != selection else { return }
            UserDefaultsCodec.saveJSON(selection, key: Self.storageKey)
            Log.debug("[AccentColorPreferenceStore] selection changed")
            applyToAllWindows()
        }
    }

    /// Couleur effective résolue depuis `selection`.
    var color: Color {
        switch selection {
        case .preset(let index):
            let safeIndex = max(0, min(index, Self.presets.count - 1))
            return Self.presets[safeIndex]
        case .custom(let red, let green, let blue):
            return Color(red: red, green: green, blue: blue)
        }
    }

    /// Binding lu/écrit en `Color` pour le `ColorPicker`. Tout set passe par `.custom`.
    var customColorBinding: Binding<Color> {
        Binding(
            get: { self.color },
            set: { newColor in
                let ui = UIColor(newColor)
                var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
                guard ui.getRed(&r, green: &g, blue: &b, alpha: &a) else { return }
                self.selection = .custom(red: Double(r), green: Double(g), blue: Double(b))
            }
        )
    }

    private init() {
        if let stored = UserDefaultsCodec.loadJSON(AccentColorSelection.self, key: Self.storageKey) {
            self.selection = stored
        } else {
            self.selection = .preset(0) // bleu — défaut système iOS
        }
        applyToAllWindows()
    }

    /// Force `tintColor` sur toutes les windows actives (sheets incluses).
    func applyToAllWindows() {
        let uiColor = UIColor(color)
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows {
                window.tintColor = uiColor
            }
        }
    }

    func isSelectedPreset(_ index: Int) -> Bool {
        if case .preset(let current) = selection { return current == index }
        return false
    }

    var isCustom: Bool {
        if case .custom = selection { return true }
        return false
    }

    func reset() {
        selection = .preset(0)
    }
}
