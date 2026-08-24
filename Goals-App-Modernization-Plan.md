# Goals App Modernization Plan

*Prepared August 2026 — based on a review of the current SwiftUI/SwiftData codebase (deployment target iOS 17.4).*

## Where things stand today

The app is built on SwiftData models (`Goal`, `Habit`, `JournalEntry`, `Milestone`, `Folder`, `GoalHabitRelation`) with a three-tab `TabView` root (Calendar, Goals, Habits) and a separate Statistics tab reached from each detail screen. The bones are solid — the relational model between goals and habits via the `GoalHabitRelation` join model is a genuinely good pattern — but the view layer and a couple of the models have accumulated the kind of debt that builds up in any app grown feature-by-feature over a year and a half: `NavigationView` is still in use in three places (`StatisticsListView`, `AddJournalEntryForm`, `EditJournalEntryView`) even though it's been superseded by `NavigationStack` since iOS 16, and `AddJournalEntryForm` dismisses itself with the deprecated `@Environment(\.presentationMode)` while `EditJournalEntryView` right next to it already uses the modern `@Environment(\.dismiss)`. The card look used everywhere — `.padding().background(Color(.systemGray6)).cornerRadius(10).shadow(radius: 2, x: 0, y: 2)` — is copy-pasted rather than shared, so restyling the app means hunting down the same five lines in a dozen files. `StatisticsListView`, `GoalDetailView`, and `HabitDetailView` each define their own private `TabButton` struct, byte-for-byte near-identical. The pie chart and histogram are hand-drawn with `Canvas` and manual `UIBezierPath`/`UIRectCorner` interop for rounded corners, which was the only option before Swift Charts matured but now means the app is missing Dark Mode polish, Dynamic Type, and VoiceOver support that the built-in framework gives you for free. And two files — `DetailSectionHeader.swift` and `NavigationHeaderView.swift` — are sitting at 0 bytes, dead scaffolding from an earlier pass.

On the data side, `JournalEntry` is the thinnest model in the schema: just a timestamp and a text field, plus `goalId`/`habitId` properties that appear to be vestigial — the actual goal/habit association happens through the `journalEntries` arrays on `Goal` and `Habit`, not through those two ID fields. That mismatch is worth resolving before adding new fields on top of it. There's also no `createdAt` on any model, which matters once you want to distinguish "logged this today" from "backfilled an entry for last Tuesday."

The plan below is organized into four phases you can tackle in order, each one buildable and shippable on its own. Phase 0 is pure cleanup with no visual change. Phase 1 is the visual makeover. Phase 2 upgrades statistics using what the schema already gives you. Phase 3 evolves the schema itself to support real per-entry metrics. I've grounded the specific API recommendations in what's current as of iOS 26 (Liquid Glass) and today's Swift Charts, not what was current when the code was originally written.

## Phase 0 — Cleanup (do this first, no visual risk)

This phase pays down debt that would otherwise get copy-pasted into every new screen you touch in Phases 1–3.

- Swap every remaining `NavigationView` for `NavigationStack` (`StatisticsListView`, `AddJournalEntryForm`, `EditJournalEntryView`). `NavigationView` still compiles but is deprecated and doesn't get new navigation-bar behaviors going forward.
- Standardize on `@Environment(\.dismiss)` everywhere and remove the one remaining `@Environment(\.presentationMode)` usage in `AddJournalEntryForm`.
- Delete or repurpose the two empty files (`DetailSectionHeader.swift`, `NavigationHeaderView.swift`). If the intent was a shared header, that's exactly what Phase 1's `DetailHeaderView` consolidation below should become.
- Collapse the three duplicate `TabButton` private structs into one shared `Components/SegmentedTabBar.swift`, and delete the `RoundedCorner`/`UIRectCorner`/`UIBezierPath` shim in `StatisticsListView.swift` in favor of SwiftUI's native `UnevenRoundedRectangle` (iOS 16+), which does per-corner radii without dropping into UIKit.
- Consolidate the near-duplicate `headerSection`/`menuButton`/tab-navigation blocks in `GoalDetailView` and `HabitDetailView` into one shared `DetailHeaderView` and `DetailTabBar` — right now a tweak to the header layout has to be made twice.

## Phase 1 — Visual makeover

The single highest-leverage change here is extracting the repeated card styling into one modifier:

```swift
extension View {
    func cardStyle(cornerRadius: CGFloat = 10) -> some View {
        self.padding()
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
            .shadow(radius: 2, x: 0, y: 2)
    }
}
```

Every `.padding().background(Color(.systemGray6)).cornerRadius(10).shadow(...)` block across `GeneralStatisticsView`, `StatisticsDetailView`, `StatisticsListView`, `GoalDetailView`, `HabitDetailView`, and `JournalEntriesListView` becomes `.cardStyle()`. That alone means the entire app's visual identity can be adjusted from one place going forward, and it's the change that makes everything after it faster.

Alongside that, pull the scattered color/spacing literals (`.blue`, `.green`, `.red`, `.gray`, the repeated `cornerRadius: 10`, `shadow(radius: 2)`) into a small `Theme.swift` with semantic names — `Theme.success` (currently hardcoded green for "did the habit that day"), `Theme.missed` (the red bars in the histogram), `Theme.accent`. This is what makes a future re-theme or a proper Dark Mode pass a config change instead of a grep-and-replace.

On the design-language side: your deployment target is iOS 17.4, but if you're comfortable raising it (worth doing for your own app, given how far along iOS 26 adoption is by now), the current Liquid Glass system is the visual language to adopt rather than flat `Color.blue` fills. Concretely, that means:

- Replacing the solid blue circular floating-action buttons in `GoalDetailView`/`HabitDetailView` with `.buttonStyle(.glass)`, or an explicit `.glassEffect(.regular.interactive(), in: .circle)`, which gets you the scale response and touch-point illumination for free.
- Wrapping the FAB and its expanding menu in a `GlassEffectContainer(spacing: 40)` so the two elements merge visually instead of rendering as separate overlapping panes, and using `.glassEffectID(_:in:)` with a `@Namespace` for a smooth morph when the menu opens.
- Applying `.glassEffect(.regular.tint(Theme.accent.opacity(0.6)))` to the segmented tab bars (currently a flat `Color(.systemGray6)` background) so the selected-tab pill reads as a physical control rather than a colored rectangle.
- If you'd rather stay on iOS 17.4 as the floor, the same visual direction is approximated with `.background(.ultraThinMaterial)`/`.regularMaterial`, which is already available at your current deployment target — you'd gate the true glass APIs behind `if #available(iOS 26, *)` and fall back to material backgrounds below that, which is a reasonable middle ground if you have other people on older devices.

Small polish items worth folding into the same pass: a consistent type scale (screen titles as `.largeTitle.bold()`, section headers as `.headline`, everything currently using ad hoc `.font()` calls brought in line), and replacing the stringly-typed `iconColor: String` on `Folder` (currently free text like `"orange"`) with a small closed enum the same way `FolderType` already is — it's the same pattern, just not applied consistently yet.

## Phase 2 — Statistics upgrade

The biggest single win here is migrating `PieChartView` and `HistogramView` off hand-rolled `Canvas` drawing and onto Swift Charts, which has matured a lot since this code was first written and now handles the things you're missing (Dark Mode, Dynamic Type, VoiceOver/Audio Graphs) automatically:

- `PieChartView`'s manual arc-angle math and its `updateSelectedSlice` hit-testing (computing `atan2` against slice boundaries by hand) is replaced by `SectorMark(angle: .value("Count", slice.value))`, with `.chartXSelection`/`.chartGesture` giving you tap-to-highlight without the custom trigonometry. Adding `innerRadius: .ratio(0.6)` turns it into a donut with room for a center total label via `.chartBackground`.
- `HistogramView`'s hand-computed Y-axis scaling (`calculateYAxisScale`) and manually spaced `HStack` of `Rectangle` bars is replaced by `BarMark(x: .value("Week", bin.weekNumber), y: .value("Count", bin.count))`, which gives you gridlines, axis labels, and scrolling behavior built in.

The second big structural fix is that the streak/consistency math is currently implemented three separate times — once in `StatisticsListView` (`longestStreak`, `mostProductiveDay`), once in `StatisticsDetailView` (`getCurrentStreak`, `getLongestStreak`, `getConsistencyRate`, and five more), and a third abbreviated version in `GeneralStatisticsView` (`currentStreak`). All three are computing the same thing from `[Date]` with copy-pasted logic. Pulling this into one `JournalAnalytics` utility (or a `[Date]` extension) that every view calls means a bug fix or a new stat only has to be written once, and it becomes realistically unit-testable, which the current per-view private-method version isn't. This same pass is a good place to move `StatisticsDetailView`'s 500+ lines of calculation out of the view struct and into an `@Observable` `StatisticsViewModel` (the `@Observable` macro, available at your iOS 17.4 target, removes the `@Published`/`ObservableObject` boilerplate `CalendarViewModel` currently carries too) — the view becomes a much thinner layout description, and the math becomes something you can test against fixture dates.

Worth fixing while you're in that file: the per-goal completion percentage in `StatisticsListView.statisticsCard` divides `daysWorked` by a hardcoded `365.0`, which reads wrong for any goal younger or older than exactly a year — it should divide by days-since-the-goal-was-created instead (which requires the `createdAt` field described in Phase 3). And the `isCompleted` checkmark badge is currently detected by casting the destination view back to `StatisticsDetailView` and pattern-matching its `item` case just to read one boolean — passing `isCompleted` in as a plain parameter would remove a genuinely fragile bit of code.

With the Swift Charts migration and the shared analytics engine in place, a few new statistics become cheap to add because the underlying data already supports them, it's just not surfaced anywhere yet:

- A proper contribution-graph "year in review" — you already have `YearGridView`/`HalfYearGridView` showing presence/absence per day; shading by entry *count* per day (not just yes/no) turns it into the GitHub-style heatmap this data is begging to become.
- Week-over-week and month-over-month trend deltas (▲/▼ with a percentage) next to the existing snapshot numbers, so "12 days active" becomes "12 days active, up from 8 last month."
- A goal-velocity indicator: comparing `daysWorked` against `daysRemaining` and milestone completion pace to flag whether a goal is actually on track for its deadline, rather than just showing the two numbers side by side as it does now.
- A side-by-side ranking across goals/habits by consistency rate — today you can only view one item's stats or the aggregate "all," nothing in between.
- Since `GoalHabitRelation` already models which habits feed which goals, a correlation view — do the weeks you logged the related habit also correlate with goal journal activity — is a natural chart to add now that it wouldn't need any new schema.

## Phase 3 — Journal metrics (schema evolution)

This is the phase that actually adds "metrics to journals," and it's schema work, so it's worth sequencing carefully. Every `@Model` change below should follow the same lightweight-migration pattern the codebase already uses (`Milestone.completionCriteria` was added after the fact as `var completionCriteria: Bool = false` with a default) — SwiftData handles additive optional/defaulted properties automatically, no custom `VersionedSchema` migration plan required, as long as you're only adding fields, not removing or retyping existing ones.

Before adding anything new, it's worth resolving `JournalEntry.goalId`/`habitId` — they look unused (the real association is the `journalEntries` array on `Goal`/`Habit`), and either wiring them up properly or removing them will make the model easier to reason about before you extend it.

Fields worth adding, roughly in the order they'd pay off:

- `createdAt: Date` (set once, never edited) alongside the existing `timestamp` (which the user can already backdate) — this is what lets you eventually distinguish "entries logged today" from "entries backfilled for a past date," and it's a prerequisite for the Phase 2 fix to the goal-completion percentage.
- A mood/energy rating — an `Int` (1–5) or a small `MoodLevel` enum stored the same way `FolderType` already is — captured at entry time via a segmented or emoji picker in `AddJournalEntryForm`/`EditJournalEntryView`. This is also a natural recolor target for the histogram bars (currently binary green/red for "did/didn't"), and feeds a mood-trend line chart for free once Phase 2's Swift Charts work is in place.
- Tags — either `[String]` for something quick, or a proper `Tag` `@Model` with a join table mirroring the `GoalHabitRelation` pattern already established, if you want tags to be reusable/renameable across entries. The latter is more schema work but reuses a pattern you've already built once, and it plugs directly into the `SectorMark` pie chart work from Phase 2 for a "time by tag" breakdown.
- A derived `wordCount` (computed from `text`, no storage needed) and an optional `minutesSpent: Int?` for anyone who wants to log effort/duration, unlocking a "time invested" stat next to the existing day-count numbers.
- An optional link from a `JournalEntry` to a specific `Milestone` (`milestone: Milestone?`), so an entry can record "this is the one where I hit the milestone." Right now `Milestone.dateCompleted` and `JournalEntry.timestamp` are two completely separate timelines with no relationship between them, even though conceptually they're often the same moment.
- An optional photo/attachment for progress photos — worth storing as a file reference (filename in the app's documents directory) rather than raw `Data` in the SwiftData store, to keep the database itself lean as entries accumulate.

Once a couple of these land, the natural UI extension is a fourth "Insights" tab alongside the existing Notes/Milestones/Journal tabs in `GoalDetailView`/`HabitDetailView` — mood-over-time and top-tags charts, built on the same Swift Charts components from Phase 2, plus small badges (word count, mood emoji) on each row in `JournalEntriesListView` so the new data is visible without opening an entry.

## Suggested sequencing

Phase 0 first — it's pure risk-free cleanup and everything after it is easier once the duplication is gone. Phase 1 next, since the `cardStyle()` extraction alone touches most files once and gives you an immediately visible result to check against. Phase 2 can follow independently of Phase 3 — it doesn't need any new schema, just a data-layer refactor and a charting-library swap. Phase 3 is the one to save for last (or run in parallel on a branch), since it's the only phase touching the persisted schema and deserves its own testing pass on a copy of your real data before it ships.

Sources consulted for current (2026) API guidance:
- [Liquid Glass SwiftUI iOS 26: Complete Guide — Swift Crafted](https://swiftcrafted.dev/article/mastering-liquid-glass-swiftui-complete-guide-ios-26-design-language)
- [Swift Charts: SwiftUI Complete Guide 2026 — Swift Crafted](https://swiftcrafted.dev/article/swift-charts-complete-guide-data-visualization-swiftui)
