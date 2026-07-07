import SwiftUI
import UIKit

@main
/// Point d'entrée de l'application. Instancie les stores partagés en
/// `@StateObject` (singletons `.shared`) et les injecte via l'environnement,
/// puis applique le thème choisi à la racine.
struct TomorrowPayApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    @StateObject private var transactions = TransactionStore.shared
    @StateObject private var rate = ConversionRateStore.shared
    @StateObject private var appTheme = AppThemePreferenceStore.shared
    @StateObject private var accentColor = AccentColorPreferenceStore.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(transactions)
                .environmentObject(rate)
                .environmentObject(appTheme)
                .environmentObject(accentColor)
                .tint(accentColor.color)
                .preferredColorScheme(appTheme.theme.colorScheme)
        }
    }
}

/// AppDelegate minimal — sert à ré-appliquer thème et couleur d'accent au
/// retour au premier plan (les windows peuvent avoir été recréées).
final class AppDelegate: NSObject, UIApplicationDelegate {
    func applicationDidBecomeActive(_ application: UIApplication) {
        AppThemePreferenceStore.shared.reapplyIfFollowingSystem()
        AccentColorPreferenceStore.shared.applyToAllWindows()
        application.installTapToDismissKeyboard()
    }
}
