import SwiftUI

/// A single option shown in a ``SegmentedTabBar``.
struct SegmentedTabBarItem<Tab: Hashable> {
    let tab: Tab
    let title: String
    let icon: String?

    init(_ tab: Tab, title: String, icon: String? = nil) {
        self.tab = tab
        self.title = title
        self.icon = icon
    }
}

/// A reusable Liquid Glass segmented control used across Statistics, Goal Detail,
/// and Habit Detail. Replaces three near-identical private `TabButton` structs
/// that previously lived in those views.
struct SegmentedTabBar<Tab: Hashable>: View {
    let items: [SegmentedTabBarItem<Tab>]
    @Binding var selection: Tab

    var body: some View {
        GlassEffectContainer(spacing: 4) {
            HStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.offset) { index, item in
                    Button {
                        withAnimation(.easeOut(duration: 0.2)) {
                            selection = item.tab
                        }
                    } label: {
                        HStack(spacing: 4) {
                            if let icon = item.icon {
                                Image(systemName: icon)
                            }
                            Text(item.title)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .foregroundColor(selection == item.tab ? Theme.accent : .secondary)
                    }
                    .buttonStyle(.plain)
                    .background {
                        if selection == item.tab {
                            Color.clear
                                .glassEffect(.regular.tint(Theme.accent.opacity(0.5)).interactive(), in: segmentShape(for: index))
                        }
                    }
                }
            }
        }
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: Theme.cellCornerRadius))
    }

    /// Rounds only the outer edge of the first/last segment so the selection
    /// highlight matches the container's corner radius, using SwiftUI's
    /// native `UnevenRoundedRectangle` instead of a hand-rolled UIBezierPath shim.
    private func segmentShape(for index: Int) -> UnevenRoundedRectangle {
        let radius = Theme.cellCornerRadius
        guard items.count > 1 else {
            return UnevenRoundedRectangle(topLeadingRadius: radius, bottomLeadingRadius: radius, bottomTrailingRadius: radius, topTrailingRadius: radius)
        }
        if index == 0 {
            return UnevenRoundedRectangle(topLeadingRadius: radius, bottomLeadingRadius: radius, bottomTrailingRadius: 0, topTrailingRadius: 0)
        } else if index == items.count - 1 {
            return UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: 0, bottomTrailingRadius: radius, topTrailingRadius: radius)
        } else {
            return UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: 0, bottomTrailingRadius: 0, topTrailingRadius: 0)
        }
    }
}
