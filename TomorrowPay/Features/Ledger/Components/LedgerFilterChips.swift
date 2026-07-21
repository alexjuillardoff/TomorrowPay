import SwiftUI

/// Rangée horizontale de chips pour filtrer le carnet : Tout · Recharges · une
/// puce par catégorie de dépense. La puce active adopte la couleur de sa catégorie.
struct LedgerFilterChips: View {
    @Binding var selection: LedgerFilter

    private struct Option: Identifiable {
        let filter: LedgerFilter
        let title: String
        let systemImage: String
        let color: Color
        var id: LedgerFilter { filter }
    }

    private var options: [Option] {
        var result: [Option] = [
            Option(filter: .all, title: String(localized: "Tout"), systemImage: "square.grid.2x2", color: .accentColor),
            Option(filter: .topUps, title: String(localized: "Recharges"), systemImage: "plus.circle.fill", color: .green)
        ]
        for category in TransactionCategory.allCases {
            result.append(Option(filter: .category(category), title: category.localizedTitle,
                                 systemImage: category.systemImage, color: category.color))
        }
        return result
    }

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(options) { option in
                    chip(option)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 2)
        }
    }

    private func chip(_ option: Option) -> some View {
        let isSelected = selection == option.filter
        return Button {
            selection = option.filter
        } label: {
            Label(option.title, systemImage: option.systemImage)
                .font(.tpBadgeLabel)
                .foregroundStyle(isSelected ? .white : option.color)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    Capsule().fill(isSelected ? option.color : option.color.opacity(0.12))
                )
        }
        .buttonStyle(.plain)
    }
}
