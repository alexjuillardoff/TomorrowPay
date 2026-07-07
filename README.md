# TomorrowPay

**Convertis et suis ta monnaie Tomorrowland — les Perles — face à l'euro, directement depuis ton iPhone.**

À Tomorrowland, on paie tout en cashless avec des **Perles** qu'on recharge avec de
l'argent réel. TomorrowPay t'aide à garder le contrôle de ton budget festival :
convertir en un coup d'œil, suivre l'évolution de ton solde en Perles, et savoir
exactement **combien tu as dépensé en euros**.

> App iOS SwiftUI native, sans dépendance externe, données 100 % locales.
> Design et conventions inspirés de [RideXplorers](https://github.com/alexjuillardoff).

---

## ✨ Fonctionnalités

- **Convertisseur Perles ↔ Euros** — bidirectionnel, en temps réel, au taux courant.
- **Suivi du solde en Perles** — solde à jour, sa valeur en euros, et une **courbe
  d'évolution** dans le temps (Swift Charts).
- **Suivi des dépenses en euros** — deux indicateurs complémentaires :
  - **Rechargé** : les euros réellement payés pour créditer des Perles (ton budget réel).
  - **Consommé** : l'équivalent en euros des Perles réellement dépensées en achats.
- **Carnet d'opérations** — recharges et achats loggés (libellé, catégorie, date),
  suppression par balayage. Le solde et les dépenses en sont dérivés automatiquement.
- **Taux modifiable** — ajuste la valeur d'une Perle selon l'édition Tomorrowland.
- **Synchro bracelet (optionnelle)** — importe automatiquement ton historique réel de
  recharges/achats depuis ton compte Tomorrowland : tu te connectes dans une WebView,
  l'app capte l'historique WeezPay et le fusionne (sans doublons). Aucun mot de passe ni
  jeton n'est stocké par l'app.
- **Personnalisation** — thème clair / sombre / système et couleur d'accentuation.
- **100 % local & privé** — aucune donnée ne quitte l'appareil (persistance `UserDefaults`).

---

## 🧭 Aperçu

| Convertir | Solde | Réglages |
|---|---|---|
| Perles ↔ Euros au taux courant | Solde, KPI € et courbe d'évolution | Taux, thème, couleur d'accent |

*(Captures d'écran à ajouter.)*

---

## 🏗️ Architecture

App **SwiftUI** structurée en **MVVM léger**, sans dépendance externe (frameworks Apple only).

```
TomorrowPay/
├── App/                     Point d'entrée, TabView, onglets
│   ├── TomorrowPayApp.swift  @main — injecte les stores, applique thème + accent
│   ├── ContentView.swift     TabView : Convertir · Solde · Réglages
│   └── AppTab.swift
├── UI/                      Design system & composants cross-feature
│   ├── Font+TomorrowPay.swift  fonts sémantiques scalables (tpHeroMetric, tpMetricValue…)
│   └── Components/            MetricBlock + MetricsRow, BalanceChart (Swift Charts)
├── Features/                Une feature = un dossier
│   ├── Converter/            ConverterView + ConverterViewModel
│   ├── Ledger/               LedgerView, LedgerViewModel, AddTransactionView, TransactionRow
│   ├── Settings/             SettingsView (taux, thème, accent, reset)
│   └── Sync/                 WalletSyncView + WebView + Mapper (import bracelet WeezPay)
└── Shared/
    ├── Domain/              Transaction (modèle Codable)
    ├── Support/Core/        UserDefaultsCodec, Log, Formatting
    └── Stores/              TransactionStore, ConversionRateStore,
                             AppThemePreferenceStore, AccentColorPreferenceStore
```

### Modèle de données

Une seule entité, `Transaction`, persistée localement :

| Champ | Type | Rôle |
|---|---|---|
| `kind` | `.topUp` / `.purchase` | recharge ou achat |
| `pearls` | `Double` | Perles créditées (recharge) ou débitées (achat) |
| `euros` | `Double?` | euros payés (recharge) ; `nil` pour un achat |
| `label`, `category`, `date` | | libellé, catégorie d'achat, horodatage |

Les grandeurs affichées sont **dérivées** dans `LedgerViewModel` :

- **Solde Perles** = Σ recharges − Σ achats
- **Euros rechargés** = Σ des euros payés en recharge
- **Équivalent € consommé** = (Σ Perles dépensées) × taux
- **Points de la courbe** = solde cumulé, trié par date

Le **taux** (`ConversionRateStore`, euros par Perle) est la source unique du convertisseur
et du calcul des dépenses.

---

## 🚀 Build & exécution

**Prérequis** : macOS + Xcode 26, cible **iOS 26**.

### Simulateur

```bash
xcodebuild -project TomorrowPay.xcodeproj -scheme TomorrowPay \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max' build
```

### iPhone physique (signé)

```bash
xcodebuild -project TomorrowPay.xcodeproj -scheme TomorrowPay -configuration Debug \
  -destination 'platform=iOS,id=<UDID_DE_TON_IPHONE>' \
  -allowProvisioningUpdates build
```

Puis installer et lancer sans fil :

```bash
xcrun devicectl device install app  --device <UDID> <chemin>/TomorrowPay.app
xcrun devicectl device process launch --device <UDID> com.tomorrowpay.app
```

> Le plus simple reste d'ouvrir `TomorrowPay.xcodeproj` dans Xcode, sélectionner ton
> iPhone et faire ⌘R. La signature de code requiert un compte développeur Apple
> (renseigne ton *Team* dans les réglages de signature du target).

Le projet utilise des **groupes synchronisés au système de fichiers**
(`PBXFileSystemSynchronizedRootGroup`) : déposer un nouveau fichier Swift dans le dossier
`TomorrowPay/` suffit, aucun `.pbxproj` à éditer.

---

## 🎨 Conventions

- **Typographie scalable** : fonts sémantiques / helpers `Font.tp*` — jamais `.font(.system(size:))`.
- **Couleurs système** (`.primary`, `Color(.systemGray6)`, `Color.accentColor`).
- **Cartes** : `RoundedRectangle(cornerRadius: 18)` remplie `systemGray6` + stroke `systemGray5`.
- **Persistance** : `UserDefaultsCodec` (JSON) + stores `@MainActor ObservableObject` `.shared`.
- **UI en français** via `String(localized:)`. Journalisation via `Log`, jamais `print()`.
- **iOS 26 strict** : pas de `#available`, pas de fallbacks.
- **Fermeture du clavier native** : tap hors du champ + glisser vers le bas
  (`.scrollDismissesKeyboard(.interactively)`), sans barre d'accessoires — le clavier
  `decimalPad` n'ayant pas de touche retour.

---

## 🗺️ Idées d'évolution

- Icône d'app dédiée
- Répartition des dépenses par catégorie (camembert)
- Export CSV / partage du carnet
- Widget « solde restant » sur l'écran d'accueil
- Objectif de budget avec alerte

---

## 📄 Licence

Projet personnel. Tomorrowland et « Perles » sont des marques de leurs propriétaires
respectifs ; cette app est un outil non officiel, sans affiliation.
