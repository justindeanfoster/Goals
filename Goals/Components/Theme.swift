import SwiftUI

/// Centralized visual tokens for the Goals app. Extracted from the
/// `.padding().background(Color(.systemGray6)).cornerRadius(_).shadow(...)`
/// block that was previously copy-pasted across ~18 views, and from the
/// `.green`/`.red`/`.blue` literals scattered through the calendar grids,
/// histogram, and completion badges.
enum Theme {
    static let cardCornerRadius: CGFloat = 10
    static let cellCornerRadius: CGFloat = 8
    static let cardShadowRadius: CGFloat = 2

    /// "Did this today" / completed / on-track indicator (calendar dots,
    /// histogram bars with entries, completed-goal checkmarks and strokes).
    static let success = Color.green
    /// Neutral "no entry logged" indicator (the small day dots in list rows).
    static let inactive = Color.gray
    /// "Zero entries this week" warning used only in the frequency histogram.
    static let alert = Color.red
    /// Primary accent used for links, selected tab state, and interactive highlights.
    static let accent = Color.blue
}

extension View {
    /// Background + rounded corners only, no padding assumed — for call sites
    /// that need bespoke padding before applying the shared look.
    func cardBackground(cornerRadius: CGFloat = Theme.cardCornerRadius) -> some View {
        self
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            .shadow(radius: Theme.cardShadowRadius, x: 0, y: 2)
    }

    /// Lighter variant with no shadow, for nested cells inside an
    /// already-carded container (milestone tiles, filter rows, etc.).
    func cellBackground(cornerRadius: CGFloat = Theme.cellCornerRadius) -> some View {
        self
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
    }

    /// The app's standard "card" look: default padding, system-gray6
    /// background, rounded corners, and a soft drop shadow.
    func cardStyle(cornerRadius: CGFloat = Theme.cardCornerRadius) -> some View {
        self.padding().cardBackground(cornerRadius: cornerRadius)
    }

    /// The app's standard "cell" look: default padding, system-gray6
    /// background, rounded corners, no shadow.
    func cellStyle(cornerRadius: CGFloat = Theme.cellCornerRadius) -> some View {
        self.padding().cellBackground(cornerRadius: cornerRadius)
    }
}
