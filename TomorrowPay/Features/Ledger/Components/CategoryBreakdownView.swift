import SwiftUI

/// Répartition des dépenses par catégorie, façon budget : libellé, montant € et
/// barre de progression proportionnelle à la plus grosse catégorie.
struct CategoryBreakdownView: View {
    let items: [CategorySpending]
    let maxPearls: Double

    var body: some View {
        VStack(spacing: 14) {
            ForEach(items) { item in
                VStack(spacing: 5) {
                    HStack(spacing: 8) {
                        Label(item.category.localizedTitle, systemImage: item.category.systemImage)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(item.category.color)
                        Spacer(minLength: 8)
                        Text(Formatting.euros(item.euros))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                            .monospacedDigit()
                        Text(verbatim: "· \(Formatting.pearls(item.pearls))")
                            .font(.tpMetadata)
                            .foregroundStyle(.secondary)
                    }
                    bar(for: item)
                }
            }
        }
    }

    private func bar(for item: CategorySpending) -> some View {
        GeometryReader { geometry in
            let fraction = maxPearls > 0 ? item.pearls / maxPearls : 0
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color(.systemGray5))
                Capsule()
                    .fill(item.category.color)
                    .frame(width: max(6, geometry.size.width * fraction))
            }
        }
        .frame(height: 6)
    }
}
