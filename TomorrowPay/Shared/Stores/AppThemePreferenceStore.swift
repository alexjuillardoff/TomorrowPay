import Combine
import Foundation
import SwiftUI
import UIKit

/// Apparence choisie par l'utilisateur (clair / sombre / système).
/// `system` suit le réglage iOS. Version allégée du store RideXplorers.
enum AppTheme: String, CaseIterable, Codable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var localizedTitle: String {
        switch self {
        case .system: return String(localized: "Apparence de l'appareil")
        case .light:  return String(localized: "Mode clair")
        case .dark:   return String(localized: "Mode sombre")
        }
    }

    var systemImage: String {
        switch self {
        case .system: return "iphone"
        case .light:  return "sun.max.fill"
        case .dark:   return "moon.fill"
        }
    }

    /// `.system` est résolu explicitement vers le style système courant :
    /// retourner `nil` ne reset pas correctement les hosting controllers modaux
    /// sur iOS 26 (la sheet reste figée dans son override précédent).
    var colorScheme: ColorScheme? {
        switch self {
        case .system: return AppTheme.resolvedSystemColorScheme
        case .light:  return .light
        case .dark:   return .dark
        }
    }

    var uiUserInterfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: return AppTheme.resolvedSystemUserInterfaceStyle
        case .light:  return .light
        case .dark:   return .dark
        }
    }

    private static var resolvedSystemUserInterfaceStyle: UIUserInterfaceStyle {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first(where: { $0.activationState == .foregroundActive })?
            .screen
            .traitCollection
            .userInterfaceStyle ?? .light
    }

    private static var resolvedSystemColorScheme: ColorScheme {
        resolvedSystemUserInterfaceStyle == .dark ? .dark : .light
    }
}

/// Persiste l'apparence choisie et l'applique à toutes les windows (sheets
/// incluses), car `.preferredColorScheme` sur la racine ne couvre pas les
/// contextes de présentation modale sur iOS 26.
@MainActor
final class AppThemePreferenceStore: ObservableObject {
    static let shared = AppThemePreferenceStore()

    private static let storageKey = "tomorrowpay.app_theme"

    @Published var theme: AppTheme {
        didSet {
            guard oldValue != theme else { return }
            UserDefaultsCodec.saveJSON(theme.rawValue, key: Self.storageKey)
            Log.debug("[AppThemePreferenceStore] theme=\(theme.rawValue)")
            applyToAllWindows()
        }
    }

    private init() {
        let stored = UserDefaultsCodec.loadJSON(String.self, key: Self.storageKey)
            .flatMap { AppTheme(rawValue: $0) }
        self.theme = stored ?? .system
        applyToAllWindows()
    }

    /// Force `overrideUserInterfaceStyle` sur toutes les windows et récursivement
    /// sur chaque view controller (enfants + présentés modalement).
    func applyToAllWindows() {
        let style = theme.uiUserInterfaceStyle
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            for window in windowScene.windows {
                window.overrideUserInterfaceStyle = style
                if let root = window.rootViewController {
                    Self.applyStyle(style, recursivelyTo: root)
                }
            }
        }
    }

    private static func applyStyle(_ style: UIUserInterfaceStyle, recursivelyTo vc: UIViewController) {
        vc.overrideUserInterfaceStyle = style
        for child in vc.children {
            applyStyle(style, recursivelyTo: child)
        }
        if let presented = vc.presentedViewController {
            applyStyle(style, recursivelyTo: presented)
        }
    }

    /// Ré-évalue `.system` au retour au premier plan.
    func reapplyIfFollowingSystem() {
        guard theme == .system else { return }
        applyToAllWindows()
        objectWillChange.send()
    }
}
