import SwiftUI

/// Onglet Solde : solde en Perles, indicateurs euros, courbe d'évolution et
/// carnet des opérations.
struct LedgerView: View {
    @EnvironmentObject private var store: TransactionStore
    @EnvironmentObject private var rate: ConversionRateStore
    @State private var isAddingTransaction = false
    @State private var isSyncing = false

    private var viewModel: LedgerViewModel {
        LedgerViewModel(transactions: store.transactions, eurosPerPearl: rate.eurosPerPearl)
    }

    var body: some View {
        NavigationStack {
            List {
                summarySection
                chartSection
                transactionsSection
            }
            .listStyle(.insetGrouped)
            .navigationTitle(AppTab.ledger.title)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        isSyncing = true
                    } label: {
                        Label(String(localized: "Synchroniser"), systemImage: "arrow.triangle.2.circlepath")
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        isAddingTransaction = true
                    } label: {
                        Label(String(localized: "Ajouter"), systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $isAddingTransaction) {
                AddTransactionView()
                    .environmentObject(store)
                    .environmentObject(rate)
            }
            .sheet(isPresented: $isSyncing) {
                WalletSyncView()
                    .environmentObject(store)
                    .environmentObject(rate)
            }
        }
    }

    // MARK: - Sections

    private var summarySection: some View {
        Section {
            VStack(spacing: 16) {
                balanceHeader
                MetricsRow {
                    MetricBlock(
                        label: String(localized: "Rechargé"),
                        value: Formatting.euros(viewModel.eurosRecharged),
                        subtitle: String(localized: "euros réellement payés"),
                        systemImage: "creditcard.fill"
                    )
                    MetricBlock(
                        label: String(localized: "Consommé"),
                        value: Formatting.euros(viewModel.eurosConsumed),
                        subtitle: String(localized: "équivalent € dépensé"),
                        systemImage: "cart.fill"
                    )
                }
            }
            .padding(.vertical, 4)
            .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
        }
    }

    private var balanceHeader: some View {
        VStack(spacing: 6) {
            Text("Solde actuel")
                .font(.tpMetricLabel)
                .textCase(.uppercase)
                .foregroundStyle(.secondary)
            Text(Formatting.pearls(viewModel.balancePearls))
                .font(.tpHeroMetric)
                .foregroundStyle(.primary)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text("≈ \(Formatting.euros(viewModel.remainingValueEuros))")
                .font(.tpMetadata)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    private var chartSection: some View {
        Section {
            BalanceChart(points: viewModel.balancePoints)
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 8, trailing: 16))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
        }
    }

    @ViewBuilder
    private var transactionsSection: some View {
        if viewModel.isEmpty {
            Section {
                emptyState
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
        } else {
            Section(String(localized: "Opérations")) {
                ForEach(viewModel.orderedTransactions) { transaction in
                    TransactionRow(transaction: transaction, eurosPerPearl: rate.eurosPerPearl)
                }
                .onDelete { offsets in
                    store.delete(at: offsets, in: viewModel.orderedTransactions)
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "sparkles")
                .font(.largeTitle)
                .foregroundStyle(.tint)
            Text("Aucune opération")
                .font(.headline)
            Text("Ajoute une recharge ou un achat avec le bouton ＋.")
                .font(.tpMetricSubtitle)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }
}

#Preview {
    LedgerView()
        .environmentObject(TransactionStore.shared)
        .environmentObject(ConversionRateStore.shared)
}
