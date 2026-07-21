import SwiftUI

/// Onglet Solde : solde en Perles, indicateurs euros, répartition par catégorie,
/// courbe d'évolution et carnet des opérations — recherche, filtres par catégorie,
/// regroupement par jour et fiche détail au tap (façon app bancaire).
struct LedgerView: View {
    @EnvironmentObject private var store: TransactionStore
    @EnvironmentObject private var rate: ConversionRateStore

    @State private var isAddingTransaction = false
    @State private var isSyncing = false
    @State private var isConfirmingDeleteAll = false
    @State private var searchText = ""
    @State private var filter: LedgerFilter = .all
    @State private var selectedTransaction: Transaction?

    private var viewModel: LedgerViewModel {
        LedgerViewModel(transactions: store.transactions, eurosPerPearl: rate.eurosPerPearl)
    }

    /// Vue « brute » (sans recherche ni filtre) : on affiche alors répartition + courbe.
    private var isUnfiltered: Bool {
        filter == .all && searchText.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var body: some View {
        NavigationStack {
            List {
                summarySection
                if !viewModel.isEmpty {
                    filterSection
                }
                if isUnfiltered {
                    breakdownSection
                    chartSection
                }
                operationsContent
            }
            .listStyle(.insetGrouped)
            .searchable(
                text: $searchText,
                placement: .navigationBarDrawer(displayMode: .automatic),
                prompt: String(localized: "Rechercher (article, lieu, catégorie)")
            )
            .navigationTitle(AppTab.ledger.title)
            .toolbar { toolbarContent }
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
            .sheet(item: $selectedTransaction) { transaction in
                TransactionDetailView(transaction: transaction, eurosPerPearl: rate.eurosPerPearl)
                    .environmentObject(store)
            }
            .confirmationDialog(
                String(localized: "Supprimer toutes les transactions ?"),
                isPresented: $isConfirmingDeleteAll,
                titleVisibility: .visible
            ) {
                Button(String(localized: "Tout supprimer"), role: .destructive) {
                    store.removeAll()
                }
                Button(String(localized: "Annuler"), role: .cancel) {}
            } message: {
                Text("Cette action est irréversible. Le carnet sera vidé pour repartir d'un import propre.")
            }
        }
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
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
        if !viewModel.isEmpty {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button(role: .destructive) {
                        isConfirmingDeleteAll = true
                    } label: {
                        Label(String(localized: "Tout supprimer"), systemImage: "trash")
                    }
                } label: {
                    Label(String(localized: "Plus"), systemImage: "ellipsis.circle")
                }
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

    private var filterSection: some View {
        Section {
            LedgerFilterChips(selection: $filter)
                .listRowInsets(EdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 0))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
        }
    }

    @ViewBuilder
    private var breakdownSection: some View {
        let breakdown = viewModel.spendingByCategory
        if !breakdown.isEmpty {
            Section(String(localized: "Dépenses par catégorie")) {
                CategoryBreakdownView(items: breakdown, maxPearls: viewModel.maxCategoryPearls)
                    .padding(.vertical, 6)
            }
        }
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
    private var operationsContent: some View {
        if viewModel.isEmpty {
            Section {
                emptyState
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
        } else {
            let sections = viewModel.daySections(filter: filter, search: searchText)
            if sections.isEmpty {
                Section {
                    noResultsState
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
            } else {
                ForEach(sections) { section in
                    Section {
                        ForEach(section.transactions) { transaction in
                            transactionRow(transaction)
                        }
                    } header: {
                        daySectionHeader(section)
                    }
                }
            }
        }
    }

    private func transactionRow(_ transaction: Transaction) -> some View {
        Button {
            selectedTransaction = transaction
        } label: {
            TransactionRow(transaction: transaction, eurosPerPearl: rate.eurosPerPearl)
        }
        .buttonStyle(.plain)
        .swipeActions(edge: .trailing) {
            Button(role: .destructive) {
                store.delete(transaction)
            } label: {
                Label(String(localized: "Supprimer"), systemImage: "trash")
            }
        }
    }

    private func daySectionHeader(_ section: DaySection) -> some View {
        let credit = section.netPearls >= 0
        let euros = abs(section.netPearls) * rate.eurosPerPearl
        return HStack(alignment: .firstTextBaseline) {
            Text(section.title)
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 1) {
                Text(verbatim: Formatting.signedPearls(section.netPearls, credit: credit))
                    .foregroundStyle(credit ? .green : .secondary)
                    .monospacedDigit()
                Text(verbatim: "\(credit ? "+" : "−")\(Formatting.euros(euros))")
                    .foregroundStyle(.secondary)
            }
        }
        .font(.tpMetadata)
        .textCase(nil)
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Image(systemName: "sparkles")
                .font(.largeTitle)
                .foregroundStyle(.tint)
            Text("Aucune opération")
                .font(.headline)
            Text("Ajoute une recharge ou un achat avec le bouton ＋, ou synchronise ton bracelet.")
                .font(.tpMetricSubtitle)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }

    private var noResultsState: some View {
        VStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            Text("Aucun résultat")
                .font(.headline)
            Text("Aucune opération ne correspond à ce filtre ou à cette recherche.")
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
