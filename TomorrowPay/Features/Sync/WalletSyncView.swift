import SwiftUI

/// Écran de synchronisation du bracelet : l'utilisateur se connecte à son compte
/// Tomorrowland dans la WebView, et l'app importe automatiquement l'historique
/// des recharges/achats capté au vol.
struct WalletSyncView: View {
    @EnvironmentObject private var store: TransactionStore
    @EnvironmentObject private var rate: ConversionRateStore
    @Environment(\.dismiss) private var dismiss

    @State private var status: Status = .waiting
    @State private var lastSyncCount: Int?

    private enum Status: Equatable {
        case waiting
        case imported(Int)
        case upToDate
        case unreadable
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if let url = WeezPay.walletPageURL {
                    WalletSyncWebView(url: url) { capturedURL, body in
                        handleCapture(url: capturedURL, body: body)
                    }
                } else {
                    ContentUnavailableView(
                        "Lien indisponible",
                        systemImage: "exclamationmark.triangle",
                        description: Text("Impossible d'ouvrir la page bracelets.")
                    )
                }
                statusBar
            }
            .navigationTitle("Synchroniser")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(String(localized: "Terminé")) { dismiss() }
                }
            }
        }
    }

    private var statusBar: some View {
        HStack(spacing: 10) {
            Image(systemName: statusIcon)
                .foregroundStyle(statusColor)
            Text(statusText)
                .font(.tpMetadata)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.bar)
    }

    private var statusIcon: String {
        switch status {
        case .waiting:    return "person.crop.circle"
        case .imported:   return "checkmark.circle.fill"
        case .upToDate:   return "checkmark.circle"
        case .unreadable: return "exclamationmark.triangle.fill"
        }
    }

    private var statusColor: Color {
        switch status {
        case .imported:   return .green
        case .unreadable: return .orange
        default:          return .secondary
        }
    }

    private var statusText: String {
        switch status {
        case .waiting:
            return String(localized: "Connecte-toi à ton compte Tomorrowland pour importer ton historique.")
        case .imported(let count):
            return String(localized: "\(count) opération(s) importée(s).")
        case .upToDate:
            return String(localized: "Déjà à jour — aucune nouvelle opération.")
        case .unreadable:
            return String(localized: "Historique reçu mais illisible.")
        }
    }

    private func handleCapture(url: String, body: String) {
        guard WeezPay.isHistory(url) else { return }
        guard let data = body.data(using: .utf8) else {
            status = .unreadable
            return
        }
        do {
            let items = try WalletSyncMapper.decodeHistory(data)
            let transactions = WalletSyncMapper.transactions(from: items, eurosPerPearl: rate.eurosPerPearl)
            let added = store.merge(transactions)
            lastSyncCount = added
            status = added > 0 ? .imported(added) : .upToDate
        } catch {
            Log.error("[WalletSync] décodage historique: \(error)")
            status = .unreadable
        }
    }
}
