import SwiftUI
import UIKit

/// Conteneur racine : `TabView` à trois onglets (Convertir / Solde / Réglages).
struct ContentView: View {
    @EnvironmentObject private var accentColor: AccentColorPreferenceStore
    @State private var selection: AppTab = .ledger

    var body: some View {
        TabView(selection: $selection) {
            ConverterView()
                .tabItem { Label(AppTab.converter.title, systemImage: AppTab.converter.systemImage) }
                .tag(AppTab.converter)

            LedgerView()
                .tabItem { Label(AppTab.ledger.title, systemImage: AppTab.ledger.systemImage) }
                .tag(AppTab.ledger)

            SettingsView()
                .tabItem { Label(AppTab.settings.title, systemImage: AppTab.settings.systemImage) }
                .tag(AppTab.settings)
        }
        .task {
            // Cold launch : la scene n'était pas connectée quand les stores ont
            // été matérialisés — on rejoue l'application du thème et du tint,
            // et on installe le tap-hors-champ qui referme le clavier.
            AppThemePreferenceStore.shared.applyToAllWindows()
            accentColor.applyToAllWindows()
            UIApplication.shared.installTapToDismissKeyboard()
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(TransactionStore.shared)
        .environmentObject(ConversionRateStore.shared)
        .environmentObject(AppThemePreferenceStore.shared)
        .environmentObject(AccentColorPreferenceStore.shared)
}
