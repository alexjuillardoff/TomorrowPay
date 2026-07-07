import Charts
import SwiftUI

/// Courbe d'évolution du solde en Perles dans le temps. Style RideXplorers :
/// `LineMark` accentué 2pt arrondi + dégradé sous la courbe, dans une carte
/// `systemGray6` / `systemGray5`.
struct BalanceChart: View {
    let points: [BalancePoint]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Évolution du solde")
                .font(.tpMetricLabel)
                .textCase(.uppercase)
                .foregroundStyle(.secondary)

            if points.count < 2 {
                emptyState
            } else {
                chart
            }
        }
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

    private var chart: some View {
        Chart(points) { point in
            AreaMark(
                x: .value("Date", point.date),
                y: .value("Solde", max(point.balance, 0))
            )
            .foregroundStyle(
                LinearGradient(
                    colors: [Color.accentColor.opacity(0.25), Color.accentColor.opacity(0.02)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .interpolationMethod(.monotone)

            LineMark(
                x: .value("Date", point.date),
                y: .value("Solde", point.balance)
            )
            .foregroundStyle(Color.accentColor)
            .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            .interpolationMethod(.monotone)
        }
        .chartYAxis {
            AxisMarks(position: .leading) { value in
                AxisGridLine()
                AxisTick()
                AxisValueLabel {
                    if let pearls = value.as(Double.self) {
                        Text(Formatting.pearlsValue(pearls))
                            .font(.caption2)
                            .monospacedDigit()
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks { value in
                AxisGridLine()
                AxisTick()
                AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                    .font(.caption2)
            }
        }
        .frame(height: 180)
    }

    private var emptyState: some View {
        VStack(spacing: 6) {
            Image(systemName: "chart.line.uptrend.xyaxis")
                .font(.title2)
                .foregroundStyle(.tertiary)
            Text("Ajoutez au moins deux opérations pour voir la courbe")
                .font(.tpMetricSubtitle)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 180)
    }
}
