import SwiftUI

/// Cellule de métrique scalable (label uppercase + valeur + sous-titre optionnel).
/// Combine les enfants pour VoiceOver et applique `minimumScaleFactor` partout
/// pour rester lisible en Dynamic Type Large. Adapté de RideXplorers.
struct MetricBlock: View {
    let label: String
    let value: String
    var subtitle: String?
    var systemImage: String?
    var iconColor: Color = .accentColor
    var alignment: HorizontalAlignment = .center

    var body: some View {
        VStack(alignment: alignment, spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.title3)
                    .foregroundStyle(iconColor)
                    .padding(.bottom, 2)
            }
            Text(label)
                .font(.tpMetricLabel)
                .textCase(.uppercase)
                .foregroundStyle(.secondary)
                .minimumScaleFactor(0.75)
            Text(verbatim: value)
                .font(.tpMetricValue)
                .foregroundStyle(.primary)
                .minimumScaleFactor(0.6)
            if let subtitle, !subtitle.isEmpty {
                Text(subtitle)
                    .font(.tpMetricSubtitle)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(textAlignment)
                    .minimumScaleFactor(0.85)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(.systemGray6).opacity(0.5))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Color(.systemGray5), lineWidth: 0.5)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel(combinedAccessibilityLabel)
    }

    private var textAlignment: TextAlignment {
        switch alignment {
        case .leading:  return .leading
        case .trailing: return .trailing
        default:        return .center
        }
    }

    private var combinedAccessibilityLabel: Text {
        if let subtitle, !subtitle.isEmpty {
            return Text("\(label), \(value), \(subtitle)")
        }
        return Text("\(label), \(value)")
    }
}

/// Disposition adaptative pour N métriques côte à côte : HStack si la place le
/// permet, sinon bascule sur une grille (2 colonnes par défaut).
struct MetricsRow<Content: View>: View {
    let columnCount: Int
    let content: () -> Content

    init(columnCount: Int = 2, @ViewBuilder content: @escaping () -> Content) {
        self.columnCount = columnCount
        self.content = content
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: 12) {
                content()
            }
            LazyVGrid(
                columns: Array(
                    repeating: GridItem(.flexible(), spacing: 12, alignment: .top),
                    count: columnCount
                ),
                spacing: 12
            ) {
                content()
            }
        }
    }
}
