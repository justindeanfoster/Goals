import SwiftUI
import Charts

struct HistogramBin {
    let count: Int
    let weekNumber: Int
}

struct MonthSection {
    let month: String
    let bins: [HistogramBin]
}

/// Weekly frequency chart built on Swift Charts' `BarMark`, replacing the
/// previous hand-drawn `Rectangle` bars and the manual `calculateYAxisScale`/
/// `calculateBarMetrics` math that used to compute gridlines and bar sizing
/// by hand. The y-axis (gridlines, labels, auto-scaling) now comes from
/// Charts for free; month labels stay as plain text under the chart so the
/// horizontal-scroll-to-most-recent behavior can keep using the same
/// `ScrollViewReader` approach already proven elsewhere in this file.
struct HistogramView: View {
    let monthSections: [MonthSection]
    let maxCount: Int  // kept for source compatibility; Charts auto-scales the y-axis
    let timeRange: TimeRange

    private struct WeeklyDataPoint: Identifiable {
        let id = UUID()
        let sortIndex: Int
        let count: Int
    }

    private let barWidth: CGFloat = 14
    private let barSpacing: CGFloat = 4

    private var dataPoints: [WeeklyDataPoint] {
        var points: [WeeklyDataPoint] = []
        var index = 0
        for section in monthSections {
            for bin in section.bins {
                points.append(WeeklyDataPoint(sortIndex: index, count: bin.count))
                index += 1
            }
        }
        return points
    }

    private var contentWidth: CGFloat {
        max(CGFloat(dataPoints.count) * (barWidth + barSpacing), 1)
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 4) {
                    Chart(dataPoints) { point in
                        BarMark(
                            x: .value("Week", point.sortIndex),
                            y: .value("Entries", point.count),
                            width: .fixed(barWidth)
                        )
                        .foregroundStyle(point.count == 0 ? Theme.alert.opacity(0.7) : Theme.success.opacity(0.7))
                        .cornerRadius(2)
                    }
                    .chartXAxis(.hidden)
                    .chartYAxis {
                        AxisMarks(position: .trailing)
                    }
                    .frame(width: contentWidth, height: 160)

                    monthLabelsRow
                        .frame(width: contentWidth)
                }
                .padding(.vertical, 4)
                .id("histogramChart")
            }
            .onAppear { scrollToEnd(proxy) }
            .onChange(of: timeRange) { _, _ in scrollToEnd(proxy) }
        }
        .frame(height: 200)
    }

    private var monthLabelsRow: some View {
        HStack(spacing: 0) {
            ForEach(monthSections, id: \.month) { section in
                Text(section.month)
                    .font(.caption)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .frame(width: CGFloat(section.bins.count) * (barWidth + barSpacing), alignment: .leading)
            }
        }
    }

    private func scrollToEnd(_ proxy: ScrollViewProxy) {
        withAnimation {
            proxy.scrollTo("histogramChart", anchor: .trailing)
        }
    }
}
