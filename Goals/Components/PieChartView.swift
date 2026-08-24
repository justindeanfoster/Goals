import SwiftUI
import Charts

struct PieSlice: Identifiable, Equatable {
    let id = UUID()
    let value: Double
    let color: Color
    let label: String

    static func == (lhs: PieSlice, rhs: PieSlice) -> Bool {
        lhs.id == rhs.id &&
        lhs.value == rhs.value &&
        lhs.label == rhs.label
    }
}

enum PieChartAlignment {
    case left, right
}

/// Donut chart built on Swift Charts' `SectorMark`, replacing the previous
/// hand-rolled `Canvas` implementation and its manual `atan2`-based hit
/// testing. Gains Dark Mode, Dynamic Type, and VoiceOver/Audio Graphs support
/// for free, and keeps the same `PieSlice`/`PieChartAlignment` API so call
/// sites elsewhere in the app are unaffected.
struct PieChartView: View {
    let slices: [PieSlice]
    let title: String
    let alignment: PieChartAlignment  // kept for source compatibility with existing call sites

    @State private var selectedValue: Double?

    init(slices: [PieSlice], title: String, alignment: PieChartAlignment = .left) {
        self.slices = slices
        self.title = title
        self.alignment = alignment
    }

    private var total: Double {
        slices.reduce(0) { $0 + $1.value }
    }

    /// Swift Charts' `chartAngleSelection` reports the cumulative data value
    /// under the touch point rather than a category directly, so we walk the
    /// running total to find which slice that value falls into — the same
    /// idea as the old manual angle-boundary walk, just driven by the chart's
    /// own hit testing instead of hand-computed trigonometry.
    private var selectedSlice: PieSlice? {
        guard let selectedValue else { return nil }
        var cumulative = 0.0
        for slice in slices {
            cumulative += slice.value
            if selectedValue <= cumulative {
                return slice
            }
        }
        return slices.last
    }

    var body: some View {
        VStack(spacing: 8) {
            if !title.isEmpty {
                Text(title)
                    .font(.headline)
            }

            Chart(slices) { slice in
                SectorMark(
                    angle: .value("Value", slice.value),
                    innerRadius: .ratio(0.55),
                    angularInset: 1.5
                )
                .foregroundStyle(slice.color)
                .opacity(selectedSlice == nil || selectedSlice?.id == slice.id ? 1 : 0.35)
                .cornerRadius(2)
            }
            .chartLegend(.hidden)
            .chartAngleSelection(value: $selectedValue)
            .chartBackground { _ in
                centerLabel
            }
            .animation(.easeOut(duration: 0.15), value: selectedValue)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 150)
    }

    @ViewBuilder
    private var centerLabel: some View {
        VStack(spacing: 2) {
            if let selectedSlice, total > 0 {
                Text(selectedSlice.label)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text("\(Int((selectedSlice.value / total) * 100))%")
                    .font(.headline)
                    .bold()
            } else if total > 0 {
                Text("Total")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                Text("\(Int(total))")
                    .font(.headline)
                    .bold()
            }
        }
        .padding(4)
    }
}
