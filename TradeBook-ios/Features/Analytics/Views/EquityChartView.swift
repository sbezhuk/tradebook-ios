import SwiftUI
import Charts

struct EquityChartView: View {
    @Environment(\.colorScheme) private var colorScheme

    enum Mode: String, CaseIterable, Identifiable {
        case equity = "Крива PnL"
        case balance = "Баланс"

        var id: String { rawValue }
    }

    let equityCurve: [EquityPoint]
    let balanceCurve: [BalancePoint]

    @State private var mode: Mode = .equity

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)

        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Динаміка")
                    .font(TradeTypography.sectionHeader)
                    .textCase(.uppercase)
                    .tracking(0.6)
                    .foregroundStyle(palette.mutedText)

                Spacer()

                if !balanceCurve.isEmpty {
                    GlassSegmentedPicker(
                        options: Mode.allCases,
                        selection: $mode
                    ) { $0.rawValue }
                    .frame(width: 190)
                }
            }

            if mode == .equity {
                equityChart(palette: palette)
            } else {
                balanceChart(palette: palette)
            }
        }
    }

    @ViewBuilder
    private func equityChart(palette: TradeBookTheme.Palette) -> some View {
        if equityCurve.isEmpty {
            emptyChartState("Недостатньо закритих угод для побудови кривої PnL", palette: palette)
        } else {
            let lastPnl = equityCurve.last?.cumulativePnl ?? 0
            let lineColor = lastPnl >= 0 ? palette.accent : Color(hex: 0xFB7185)

            Chart {
                RuleMark(y: .value("Zero", 0))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    .foregroundStyle(palette.divider)

                ForEach(Array(equityCurve.enumerated()), id: \.element.id) { index, point in
                    AreaMark(
                        x: .value("Trade", index),
                        y: .value("PnL", point.cumulativePnl)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [lineColor.opacity(0.28), lineColor.opacity(0.0)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .interpolationMethod(.catmullRom)

                    LineMark(
                        x: .value("Trade", index),
                        y: .value("PnL", point.cumulativePnl)
                    )
                    .foregroundStyle(lineColor)
                    .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round))
                    .interpolationMethod(.catmullRom)
                }
            }
            .chartXAxis(.hidden)
            .chartYAxis {
                AxisMarks(position: .trailing, values: .automatic(desiredCount: 4)) { value in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                        .foregroundStyle(palette.divider)
                    AxisValueLabel {
                        if let num = value.as(Double.self) {
                            Text(TradeFormatters.signedCurrency(num))
                                .font(TradeTypography.numericCaption)
                                .foregroundStyle(palette.mutedText)
                        }
                    }
                }
            }
            .frame(height: 190)
        }
    }

    @ViewBuilder
    private func balanceChart(palette: TradeBookTheme.Palette) -> some View {
        if balanceCurve.isEmpty {
            emptyChartState("Немає даних балансу за цей період", palette: palette)
        } else {
            let lineColor = palette.accent

            Chart {
                ForEach(Array(balanceCurve.enumerated()), id: \.element.id) { index, point in
                    AreaMark(
                        x: .value("Step", index),
                        y: .value("Balance", point.balance)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [lineColor.opacity(0.28), lineColor.opacity(0.0)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .interpolationMethod(.catmullRom)

                    LineMark(
                        x: .value("Step", index),
                        y: .value("Balance", point.balance)
                    )
                    .foregroundStyle(lineColor)
                    .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round))
                    .interpolationMethod(.catmullRom)
                }
            }
            .chartXAxis(.hidden)
            .chartYAxis {
                AxisMarks(position: .trailing, values: .automatic(desiredCount: 4)) { value in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                        .foregroundStyle(palette.divider)
                    AxisValueLabel {
                        if let num = value.as(Double.self) {
                            Text(TradeFormatters.currency(num))
                                .font(TradeTypography.numericCaption)
                                .foregroundStyle(palette.mutedText)
                        }
                    }
                }
            }
            .frame(height: 190)
        }
    }

    private func emptyChartState(_ text: String, palette: TradeBookTheme.Palette) -> some View {
        Text(text)
            .font(TradeTypography.label)
            .foregroundStyle(palette.mutedText)
            .frame(maxWidth: .infinity)
            .frame(height: 140)
    }
}
