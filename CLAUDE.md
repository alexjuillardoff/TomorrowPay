# CLAUDE.md — TomorrowPay iOS

Guide pour Claude Code travaillant sur ce projet. App neuve, volontairement simple,
dont le style et les conventions s'inspirent de RideXplorers (en beaucoup plus léger).

## WHAT

App iOS SwiftUI pour convertir la monnaie Tomorrowland (**Perles**) en euros et suivre
son budget festival.

- **Stack** : iOS 26, Swift 5/6, `@MainActor`, **aucune dépendance externe** (Apple only)
- **Architecture** : MVVM léger — stores `ObservableObject` `.shared` + vues fines
- **Tabs** : Convertir · Solde · Réglages
- **Entry** : [App/TomorrowPayApp.swift](TomorrowPay/App/TomorrowPayApp.swift) → [ContentView.swift](TomorrowPay/App/ContentView.swift)
- **Format Xcode** : `PBXFileSystemSynchronizedRootGroup` — pas besoin d'éditer le `.pbxproj`
  pour ajouter/retirer un fichier dans `TomorrowPay/`
- **Target** : `TomorrowPay` (app unique, pas de widget/extension)
- **Bundle id** : `com.tomorrowpay.app`
- **Langue** : UI **et** commentaires en français (via `String(localized:)`)

### Carte du dépôt

```
TomorrowPay/
├── App/                  TomorrowPayApp (@main + DI), ContentView (TabView), AppTab
├── UI/
│   ├── Font+TomorrowPay.swift   fonts sémantiques Font.tp* (tpHeroMetric, tpMetricValue…)
│   └── Components/       MetricBlock + MetricsRow, BalanceChart (Swift Charts)
├── Features/
│   ├── Converter/        ConverterView + ConverterViewModel
│   ├── Ledger/           LedgerView, LedgerViewModel, AddTransactionView, Components/TransactionRow
│   ├── Settings/         SettingsView
│   └── Sync/             WalletSyncView, WalletSyncWebView, WalletSyncMapper (synchro bracelet)
└── Shared/
    ├── Domain/           Transaction (Codable : kind, pearls, euros?, label, category, date, externalId?)
    ├── Support/Core/     UserDefaultsCodec, Log, Formatting
    └── Stores/           TransactionStore, ConversionRateStore,
                          AppThemePreferenceStore, AccentColorPreferenceStore
```

## WHY

Aider l'utilisateur à garder le contrôle de son budget Tomorrowland : convertir
Perles ↔ euros, suivre l'évolution du solde en Perles, et connaître les dépenses en euros
sous **deux angles** (choix produit validé) :

- **Rechargé** = Σ euros réellement payés en recharge (budget réel sorti).
- **Consommé** = équivalent euro des Perles réellement dépensées en achats (au taux).

Décisions produit figées :
- Modèle **Recharges + Achats** : chaque opération est loggée, tout le reste est dérivé.
- **Taux modifiable** (`ConversionRateStore`, euros/Perle). Défaut placeholder **1 Perle = 1,50 €**
  — à ajuster selon l'édition Tomorrowland ; pilote convertisseur ET calcul des dépenses.
- Données **100 % locales** (aucun backend, aucune auth).

## HOW

### Build / run

```bash
# Simulateur
xcodebuild -project TomorrowPay.xcodeproj -scheme TomorrowPay \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max' build

# iPhone physique du user (UDID) : 00008150-001955093ED8401C
xcodebuild -project TomorrowPay.xcodeproj -scheme TomorrowPay -configuration Debug \
  -destination 'platform=iOS,id=00008150-001955093ED8401C' \
  -allowProvisioningUpdates build

# Install + launch sans fil
APP=$(find ~/Library/Developer/Xcode/DerivedData/TomorrowPay-*/Build/Products/Debug-iphoneos \
  -maxdepth 1 -name TomorrowPay.app | head -1)
xcrun devicectl device install app  --device 00008150-001955093ED8401C "$APP"
xcrun devicectl device process launch --device 00008150-001955093ED8401C com.tomorrowpay.app
```

- **Signature** : `CODE_SIGN_STYLE = Automatic`, `DEVELOPMENT_TEAM = 76ZMP696CA`.
  Le build device nécessite `-allowProvisioningUpdates` et que le *Program License
  Agreement* Apple soit à jour (sinon erreur « PLA Update available » → l'utilisateur
  doit ré-accepter le contrat sur developer.apple.com).
- Après toute modif de code : **build & run**, le type-checking statique ne suffit pas.

### Commits — identité git obligatoire

Convention reprise de RideXplorers : tout commit doit avoir pour auteur **et** committer
`Alexis JUILLARD <alexjuillard@live.fr>`. Avant tout `git commit`, vérifier
`git config user.email`. Messages en FR, style `type(scope): description`,
**sans aucune mention Claude/IA**. Ne jamais push sans demande explicite.
Remote GitHub : compte `alexjuillardoff` (repo public).

### Conventions non-négociables

- **Typographie scalable Dynamic Type** — fonts sémantiques SwiftUI ou helpers
  [`Font.tp*`](TomorrowPay/UI/Font+TomorrowPay.swift). **Pas de `.font(.system(size:))`**.
  Cellules métriques → [`MetricBlock` / `MetricsRow`](TomorrowPay/UI/Components/MetricBlock.swift).
- **Couleurs système** uniquement (`.primary`, `Color(.systemGray6/5)`, `Color.accentColor`).
  Cartes : `RoundedRectangle(cornerRadius: 18, style: .continuous)` fill `systemGray6.opacity(0.5)`
  + stroke `systemGray5` 0.5pt. Badges : capsule `accent.opacity(0.12)`.
- **`Log.debug/error`** ([Log.swift](TomorrowPay/Shared/Support/Core/Log.swift)) — jamais `print()`. No-op en release.
- **`String(localized:)`** pour l'UI, **`Text(verbatim:)`** pour les valeurs numériques formatées.
- **Formatage centralisé** via [`Formatting`](TomorrowPay/Shared/Support/Core/Formatting.swift)
  (`euros`, `pearls`, `rate`, `parseDecimal`). Ne pas reformater à la main dans les vues.
- **iOS 26 strict** — pas de `#available`, pas de fallbacks.
- **Pas de force-unwrap.**
- **Fermeture du clavier** — approche native invisible, **pas** de barre d'accessoires
  au-dessus du clavier : tap hors d'un champ (tap global non intrusif installé via
  [`UIApplication.installTapToDismissKeyboard()`](TomorrowPay/UI/KeyboardDismiss.swift),
  `cancelsTouchesInView = false`) + `.scrollDismissesKeyboard(.interactively)` sur les
  ScrollView / Form. Indispensable car le clavier `decimalPad` n'a pas de touche retour.
  Rejouer l'install au cold launch (`ContentView.task`), à l'apparition d'une sheet
  (`.task`) et au retour foreground (`applicationDidBecomeActive`).

### Persistance & état

- Un store par préoccupation : `@MainActor final class … : ObservableObject`, singleton
  `static let shared`, `@Published`, clé namespacée `"tomorrowpay.<name>"`, décodage
  tolérant (fallback `.default`), persistance via
  [`UserDefaultsCodec`](TomorrowPay/Shared/Support/Core/UserDefaultsCodec.swift).
- Pas de SwiftData / CoreData.
- DI globale : `TomorrowPayApp` tient les stores en `@StateObject` (`.shared`) et les
  injecte via `.environmentObject`. Le thème s'applique via `.preferredColorScheme` +
  `applyToAllWindows()` (override UIKit récursif pour couvrir les sheets iOS 26) ;
  l'accent via `.tint(...)` + `UIWindow.tintColor`.

### Dérivations (ne pas dupliquer)

Toutes les grandeurs du solde vivent dans
[`LedgerViewModel`](TomorrowPay/Features/Ledger/LedgerViewModel.swift) — value type
recalculé dans le corps de la vue (reste réactif aux stores). Ne pas recalculer
solde / dépenses / points de courbe ailleurs.

### Synchro bracelet (WeezPay) — `Features/Sync/`

Import optionnel de l'historique réel du bracelet Tomorrowland. Le cashless (« Perles »)
n'est pas géré par Tomorrowland mais par **Weezevent WeezPay** (`api.nemopay.net`) ;
l'identité vient d'AWS Cognito côté `api.tomorrowland.com`, échangée en JWT WeezPay.

**Choix d'archi : on ne réimplémente PAS l'auth.** Un `WKWebView` charge
`my.tomorrowland.com/bracelets`, l'utilisateur se connecte lui-même, et un user script
injecté (`atDocumentStart`, toutes frames) surcharge `fetch`/`XMLHttpRequest` pour
**capter au vol** le corps JSON des réponses `api.nemopay.net/.../history` déjà émises
par la page (avec son propre token). Le JSON remonte à Swift via un
`WKScriptMessageHandler`. Aucun token/mot de passe manipulé ni stocké par l'app ; la
session de login persiste dans le data store WebKit.

- **Mapping** (`WalletSyncMapper`) : `amount/100` = Perles ; `type:"topup"` → recharge ;
  `topup_type:"Incentive"` → bonus à **0 €** ; sinon → achat. Chaque ligne porte un
  `externalId = "weezpay:<id>"` → `TransactionStore.merge(_:)` dédoublonne les re-synchros.
- **Limite connue** : l'API ne fournit pas les euros réellement payés pour les top-ups en
  ligne → les euros d'une recharge payée sont **estimés au taux courant**. Le taux réel se
  lit dans le champ `exchange_rate` du widget (~1,90 €/Perle sur l'édition 2026).
- **Fragile par nature** : dépend de motifs d'URL et de la forme JSON WeezPay ; org/widget
  changent à chaque édition (non codés en dur — on filtre `api.nemopay.net` + `/history`).

### Ajouter une feature

1. Créer `TomorrowPay/Features/<Name>/` (+ `Components/` si besoin) — pris automatiquement.
2. Modèle éventuel dans `Shared/Domain/`, store dans `Shared/Stores/`.
3. Vue fine + ViewModel ; injecter les stores nécessaires via `@EnvironmentObject`.
4. Onglet éventuel dans `AppTab` + `ContentView`.

## STATE (au 2026-07-07)

- App complète et fonctionnelle : compile (simulateur + device), installée et lancée
  sur l'iPhone du user. Repo public poussé sur `github.com/alexjuillardoff/TomorrowPay`.
- Clavier : fermeture par tap-hors-champ + glisser (pas de barre d'accessoires) — voir
  convention ci-dessus.
- **Synchro bracelet WeezPay** en place (import auto de l'historique via WKWebView +
  hook fetch) — compile/installe ; le flux login+capture reste à valider sur device réel.
- Pistes ouvertes : icône d'app, répartition des dépenses par catégorie, export CSV,
  widget solde, objectif de budget.
