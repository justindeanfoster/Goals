import Foundation

/// Streak, consistency, and days-worked calculations that were previously
/// implemented four separate times — with copy-pasted, near-identical logic
/// — across `StatisticsListView`, `StatisticsDetailView`,
/// `GeneralStatisticsView`, and `AccountView`. Everything here operates on
/// plain `[Date]` timestamps so any view can reuse it regardless of whether
/// it's looking at one goal, one habit, or everything combined.
enum JournalAnalytics {
    /// The distinct calendar days (start-of-day) represented by the given timestamps.
    static func uniqueDays(from timestamps: [Date], calendar: Calendar = .current) -> Set<Date> {
        Set(timestamps.map { calendar.startOfDay(for: $0) })
    }

    /// Count of distinct calendar days with at least one entry.
    static func daysWorked(_ timestamps: [Date], calendar: Calendar = .current) -> Int {
        uniqueDays(from: timestamps, calendar: calendar).count
    }

    /// Consecutive-day streak ending today or yesterday (0 if the most
    /// recent entry is older than yesterday, so a missed day resets it).
    static func currentStreak(_ timestamps: [Date], asOf now: Date = Date(), calendar: Calendar = .current) -> Int {
        let today = calendar.startOfDay(for: now)
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: today) else { return 0 }

        let days = uniqueDays(from: timestamps, calendar: calendar)
        guard let mostRecent = days.sorted(by: >).first else { return 0 }
        if mostRecent < yesterday { return 0 }

        var streak = 0
        var cursor = mostRecent
        while days.contains(cursor) {
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return streak
    }

    /// The longest run of consecutive calendar days with at least one entry, ever.
    static func longestStreak(_ timestamps: [Date], calendar: Calendar = .current) -> Int {
        let days = uniqueDays(from: timestamps, calendar: calendar).sorted()
        guard !days.isEmpty else { return 0 }

        var longest = 1
        var current = 1
        for index in 1..<days.count {
            let daysBetween = calendar.dateComponents([.day], from: days[index - 1], to: days[index]).day ?? 0
            if daysBetween == 1 {
                current += 1
                longest = max(longest, current)
            } else {
                current = 1
            }
        }
        return max(longest, current)
    }

    /// The weekday name with the most entries (e.g. "Tuesday"), or "N/A" if there are none.
    static func mostProductiveWeekday(_ timestamps: [Date], calendar: Calendar = .current) -> String {
        guard !timestamps.isEmpty else { return "N/A" }
        let weekdays = timestamps.map { calendar.component(.weekday, from: $0) }
        let counts = weekdays.reduce(into: [Int: Int]()) { $0[$1, default: 0] += 1 }
        guard let (weekday, _) = counts.max(by: { $0.value < $1.value }) else { return "N/A" }
        return calendar.weekdaySymbols[weekday - 1]
    }

    /// Percentage of `totalDays` that had at least one entry. Returns 0 when `totalDays <= 0`
    /// rather than dividing by zero.
    static func consistencyRate(daysWorked: Int, totalDays: Int) -> Int {
        guard totalDays > 0 else { return 0 }
        return Int((Double(daysWorked) / Double(totalDays)) * 100)
    }
}
