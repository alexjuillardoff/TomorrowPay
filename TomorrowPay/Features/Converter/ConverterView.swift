import SwiftUI

/// Convertisseur bidirectionnel Perles ↔ Euros au taux courant.
struct ConverterView: View {
    @EnvironmentObject private var rate: ConversionRateStore
    @StateObject private var viewModel = ConverterViewModel()
    @FocusState private var focusedField: ConverterViewModel.Field?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    amountCard(
                        title: String(localized: "Perles"),
                        systemImage: "sparkles",
                        text: $viewModel.pearlsText,
                        field: .pearls
                    )

                    swapIndicator

                    amountCard(
                        title: String(localized: "Euros"),
                        systemImage: "eurosign.circle",
                        text: $viewModel.eurosText,
                        field: .euros
                    )

                    rateFooter
                }
                .padding(16)
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(AppTab.converter.title)
            .toolbar {
                ToolbarItem(placement: .keyboard) {
                    HStack {
                        Spacer()
                        Button(String(localized: "OK")) { focusedField = nil }
                    }
                }
            }
        }
        // Recalcule le champ dépendant uniquement quand le champ source est actif.
        .onChange(of: viewModel.pearlsText) {
            if focusedField == .pearls { viewModel.syncEurosFromPearls() }
        }
        .onChange(of: viewModel.eurosText) {
            if focusedField == .euros { viewModel.syncPearlsFromEuros() }
        }
        // Le taux a changé (Réglages) → on réaligne à partir du dernier champ édité.
        .onChange(of: rate.eurosPerPearl) {
            viewModel.recompute(preferring: focusedField == .euros ? .euros : .pearls)
        }
    }

    // MARK: - Sous-vues

    private func amountCard(
        title: String,
        systemImage: String,
        text: Binding<String>,
        field: ConverterViewModel.Field
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: systemImage)
                .font(.tpMetricLabel)
                .textCase(.uppercase)
                .foregroundStyle(.secondary)

            TextField("0", text: text)
                .font(.tpHeroMetric)
                .keyboardType(.decimalPad)
                .focused($focusedField, equals: field)
                .textFieldStyle(.plain)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(.systemGray6).opacity(0.5))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color(.systemGray5), lineWidth: 0.5)
        )
    }

    private var swapIndicator: some View {
        Image(systemName: "arrow.up.arrow.down")
            .font(.headline)
            .foregroundStyle(.tint)
            .padding(10)
            .background(Color.accentColor.opacity(0.12), in: Circle())
            .accessibilityHidden(true)
    }

    private var rateFooter: some View {
        VStack(spacing: 4) {
            Text(Formatting.rate(rate.eurosPerPearl))
                .font(.tpMetadata)
                .foregroundStyle(.secondary)
            Text("Modifiable dans Réglages")
                .font(.tpMetricSubtitle)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }
}

#Preview {
    ConverterView()
        .environmentObject(ConversionRateStore.shared)
}
