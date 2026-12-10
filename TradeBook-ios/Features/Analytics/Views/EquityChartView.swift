import SwiftUI
import Charts

struct EquityChartView: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(LanguageManager.self) private var languageManager

    enum Mode: String, CaseIterable, Identifiable {
        case equity
        case balance

        var id: String { rawValue }

        var titleKey: L10n.Key {
            switch self {
            case .equity: return .chartModeEquity
            case .balance: return .chartModeBalance
            }
        }

        var title: String {
            L10n.tr(titleKey)
        }
    }

    let equityCurve: [EquityPoint]
    let balanceCurve: [BalancePoint]

    @State private var mode: Mode = .equity
    @State private var selectedIndex: Int?

    var body: some View {
        let palette = TradeBookTheme.palette(for: colorScheme)

        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(languageManager.tr(.chartDynamics))
                    .font(TradeTypography.sectionHeader)
                    .textCase(.uppercase)
                    .tracking(0.6)
                    .foregroundStyle(palette.mutedText)

                Spacer()

                if !balanceCurve.isEmpty {
                    GlassSegmentedPicker(
                        options: Mode.allCases,
                        selection: $mode
                    ) { languageManager.tr($0.titleKey) }
                    .frame(width: 190)
                    .onChange(of: mode) { _, _ in
                        selectedIndex = nil
                    }
                }
            }

            if mode == .equity {
                equityReadout(palette: palette)
                equityChart(palette: palette)
            } else {
                balanceReadout(palette: palette)
                balanceChart(palette: palette)
            }
        }
    }

    @ViewBuilder
    private func equityReadout(palette: TradeBookTheme.Palette) -> some View {
        let activePoint: EquityPoint? = {
            if let idx = selectedIndex, equityCurve.indices.contains(idx) {
                return equityCurve[idx]
            }
            return equityCurve.last
        }()

        Group {
            if let point = activePoint {
                let isSelected = selectedIndex != nil
                let cumColor = point.cumulativePnl >= 0 ? palette.accent : Color(hex: 0xFB7185)
                let deltaColor = point.pnl >= 0 ? palette.accent : Color(hex: 0xFB7185)

                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(
                            isSelected
                                ? "\(point.symbol) • \(TradeDateFormatter.display(point.date, locale: languageManager.locale))"
                                : languageManager.tr(.chartCurrentPnlHint)
                        )
                        .font(TradeTypography.caption)
                        .foregroundStyle(isSelected ? palette.secondaryText : palette.mutedText)
                        .lineLimit(1)

                        Text(TradeFormatters.signedCurrency(point.cumulativePnl))
                            .font(TradeTypography.numericLarge)
                            .foregroundStyle(cumColor)
                    }

                    Spacer()

                    if isSelected {
                        Text(languageManager.tr(.chartTradePnl, TradeFormatters.signedCurrency(point.pnl)))
                            .font(TradeTypography.numericSmall)
                            .foregroundStyle(deltaColor)
                    }
                }
            } else {
                Color.clear
            }
        }
        .frame(height: 44, alignment: .center)
    }

    @ViewBuilder
    private func balanceReadout(palette: TradeBookTheme.Palette) -> some View {
        let activePoint: BalancePoint? = {
            if let idx = selectedIndex, balanceCurve.indices.contains(idx) {
                return balanceCurve[idx]
            }
            return balanceCurve.last
        }()

        Group {
            if let point = activePoint {
                let isSelected = selectedIndex != nil
                let deltaColor = point.delta >= 0 ? palette.accent : Color(hex: 0xFB7185)

                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(
                            isSelected
                                ? "\(point.label) • \(TradeDateFormatter.display(point.date, locale: languageManager.locale))"
                                : languageManager.tr(.chartCurrentBalanceHint)
                        )
                        .font(TradeTypography.caption)
                        .foregroundStyle(isSelected ? palette.secondaryText : palette.mutedText)
                        .lineLimit(1)

                        Text(TradeFormatters.currency(point.balance))
                            .font(TradeTypography.numericLarge)
                            .foregroundStyle(palette.primaryText)
                    }

                    Spacer()

                    if isSelected {
                        Text(TradeFormatters.signedCurrency(point.delta))
                            .font(TradeTypography.numericSmall)
                            .foregroundStyle(deltaColor)
                    }
                }
            } else {
                Color.clear
            }
        }
        .frame(height: 44, alignment: .center)
    }

    @ViewBuilder
    private func equityChart(palette: TradeBookTheme.Palette) -> some View {
        if equityCurve.isEmpty {
            emptyChartState(languageManager.tr(.chartEmptyEquity), palette: palette)
        } else {
            let lastPnl = equityCurve.last?.cumulativePnl ?? 0
            let lineColor = lastPnl >= 0 ? palette.accent : Color(hex: 0xFB7185)

            Chart {
                RuleMark(y: .value(languageManager.tr(.chartAxisZero), 0))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    .foregroundStyle(palette.divider)

                ForEach(Array(equityCurve.enumerated()), id: \.element.id) { index, point in
                    AreaMark(
                        x: .value(languageManager.tr(.chartAxisTrade), index),
                        y: .value(languageManager.tr(.chartAxisPnl), point.cumulativePnl)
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
                        x: .value(languageManager.tr(.chartAxisTrade), index),
                        y: .value(languageManager.tr(.chartAxisPnl), point.cumulativePnl)
                    )
                    .foregroundStyle(lineColor)
                    .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round))
                    .interpolationMethod(.catmullRom)
                }

                if let idx = selectedIndex, equityCurve.indices.contains(idx) {
                    let point = equityCurve[idx]
                    RuleMark(x: .value(languageManager.tr(.chartAxisSelected), idx))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                        .foregroundStyle(palette.mutedText)

                    PointMark(
                        x: .value(languageManager.tr(.chartAxisSelected), idx),
                        y: .value(languageManager.tr(.chartAxisPnl), point.cumulativePnl)
                    )
                    .symbolSize(64)
                    .foregroundStyle(lineColor)
                }
            }
            .chartXSelection(value: $selectedIndex)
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
            .frame(height: 195)
        }
    }

    @ViewBuilder
    private func balanceChart(palette: TradeBookTheme.Palette) -> some View {
        if balanceCurve.isEmpty {
            emptyChartState(languageManager.tr(.chartEmptyBalance), palette: palette)
        } else {
            let lineColor = palette.accent

            Chart {
                ForEach(Array(balanceCurve.enumerated()), id: \.element.id) { index, point in
                    AreaMark(
                        x: .value(languageManager.tr(.chartAxisStep), index),
                        y: .value(languageManager.tr(.chartAxisBalance), point.balance)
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
                        x: .value(languageManager.tr(.chartAxisStep), index),
                        y: .value(languageManager.tr(.chartAxisBalance), point.balance)
                    )
                    .foregroundStyle(lineColor)
                    .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round))
                    .interpolationMethod(.catmullRom)
                }

                if let idx = selectedIndex, balanceCurve.indices.contains(idx) {
                    let point = balanceCurve[idx]
                    RuleMark(x: .value(languageManager.tr(.chartAxisSelected), idx))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [3, 3]))
                        .foregroundStyle(palette.mutedText)

                    PointMark(
                        x: .value(languageManager.tr(.chartAxisSelected), idx),
                        y: .value(languageManager.tr(.chartAxisBalance), point.balance)
                    )
                    .symbolSize(64)
                    .foregroundStyle(lineColor)
                }
            }
            .chartXSelection(value: $selectedIndex)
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
            .frame(height: 195)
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
