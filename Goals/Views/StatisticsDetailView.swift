import SwiftUI

enum StatisticsItem {
    case goal(Goal)
    case habit(Habit)
    case all(goals: [Goal], habits: [Habit])
    
    var title: String {
        switch self {
        case .goal(let goal): return goal.title
        case .habit(let habit): return habit.title
        case .all: return "Overall Statistics"
        }
    }
}

enum TimeRange {
    case allTime
    case lastMonth
    case last3Months
    case last6Months
    case year
    
    var description: String {
        switch self {
        case .allTime: return "All Time"
        case .lastMonth: return "Last Month"
        case .last3Months: return "Last 3 Months"
        case .last6Months: return "Last 6 Months"
        case .year: return "Selected Year"
        }
    }
}

struct StatisticsDetailView: View {
    let item: StatisticsItem
    @StateObject private var calendarViewModel = CalendarViewModel()
    @State private var selectedTimeRange: TimeRange = .allTime  // Changed from .year to .allTime
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                titleSection
                yearGridSection
                histogramSection
                statisticsSection
                pieChartsSection
            }
            .padding()
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: - Sections

    private var titleSection: some View {
        titleContent
            .padding(.vertical, 5)
    }
    
    private var titleContent: some View {
        Text(item.title)
            .font(.title2)
            .bold()
            .foregroundColor(.primary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var yearGridSection: some View {
        VStack(alignment: .leading) {
            HStack {
                Spacer()
                Button(action: { calendarViewModel.moveYear(by: -1) }) {
                    Image(systemName: "chevron.left")
                }
                Text("\(String(calendarViewModel.selectedYear)) Year Overview")
                    .font(.headline)
                Button(action: { calendarViewModel.moveYear(by: 1) }) {
                    Image(systemName: "chevron.right")
                }
                Spacer()
            }
            YearGridView(
                entries: getEntriesForSelectedYear(),
                calendarViewModel: calendarViewModel
            )
        }
        .cardStyle()
    }

    private var statisticsSection: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            switch selectedTimeRange {
            case .year:
                StatisticCardView(value: "\(getDaysWorkedInYear())", label: "Days Active This Year")
                StatisticCardView(value: "\(getYearConsistencyRate())%", label: "Year Consistency Rate")
            case .allTime:
                StatisticCardView(value: "\(getAllTimeDaysWorked())", label: "Days Active (All Time)")
                StatisticCardView(value: "\(getAllTimeConsistencyRate())%", label: "Overall Consistency")
            default:
                StatisticCardView(value: "\(getDaysWorked(for: selectedTimeRange))", label: "Days Active")
                StatisticCardView(value: "\(getConsistencyRate(for: selectedTimeRange))%", label: "Consistency Rate")
            }
            
            StatisticCardView(value: "\(getCurrentStreak())", label: "Current Streak")
            StatisticCardView(value: "\(getLongestStreak())", label: "Longest Streak")
            StatisticCardView(value: "\(getEntriesCount(for: selectedTimeRange))", label: "Total Entries")
            if case .goal(let goal) = item {
                StatisticCardView(value: "\(goal.daysRemaining)", label: "Days Remaining")
            }
        }
        .padding()
    }

    private var histogramSection: some View {
        VStack(alignment: .leading) {
            HStack(alignment: .center, spacing: 12) {
                Text("Frequency ")
                    .font(.headline)
                Spacer()
                Menu {
                    Picker("Time Range", selection: $selectedTimeRange) {
                        Text("All Time").tag(TimeRange.allTime)
                        Text("Last Month").tag(TimeRange.lastMonth)
                        Text("Last 3 Months").tag(TimeRange.last3Months)
                        Text("Last 6 Months").tag(TimeRange.last6Months)
                        Text("Selected Year").tag(TimeRange.year)
                    }
                } label: {
                    HStack {
                        Text(selectedTimeRange.description)
                            .frame(width: 120, alignment: .leading)
                        Image(systemName: "chevron.down")
                            .font(.caption)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .glassEffect(.regular.tint(Theme.accent.opacity(0.3)), in: RoundedRectangle(cornerRadius: Theme.cellCornerRadius))
                }
            }
            .padding(.horizontal)
            .padding(.top)
            HistogramView(
                monthSections: calendarViewModel.getWeeklyHistogramData(
                    entries: getFilteredEntries(for: selectedTimeRange),
                    timeRange: selectedTimeRange),  // Pass timeRange to CalendarViewModel
                maxCount: 50,
                timeRange: selectedTimeRange
            )
        }
        .cardStyle()
    }

    private var pieChartsSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 16) {
                if case .goal(let goal) = item {
                    VStack(alignment: .leading) {
                        Text("Journal Entry Sources")
                            .font(.headline)
                            .padding(.horizontal)
                        PieChartView(
                            slices: getJournalEntrySourceBreakdown(goal: goal),
                            title: "",
                            alignment: .left
                        )
                    }
                    .cardStyle()
                }

                if case .all(let goals, let habits) = item {
                    VStack(alignment: .leading) {
                        Text("Journal Entry Distribution")
                            .font(.headline)
                            .padding(.horizontal)
                        PieChartView(
                            slices: getOverallJournalEntryBreakdown(
                                goals: goals,
                                habits: habits,
                                timeRange: selectedTimeRange
                            ),
                            title: "",
                            alignment: .left
                        )
                    }
                    .cardStyle()
                }

                VStack(alignment: .leading) {
                    Text("Activity by Day of Week")
                        .font(.headline)
                        .padding(.horizontal)
                    PieChartView(
                        slices: getDayOfWeekBreakdown(entries: getFilteredEntries(for: selectedTimeRange)),
                        title: "",
                        alignment: .right
                    )
                }
                .cardStyle()
            }
        }
    }

    // MARK: - Helpers

    private func getEntries() -> [Date] {
        switch item {
        case .goal(let goal):
            let goalEntries = goal.journalEntries.map { $0.timestamp }
            let habitEntries = goal.relatedHabits.flatMap { $0.journalEntries.map { $0.timestamp } }
            return goalEntries + habitEntries
        case .habit(let habit):
            return habit.journalEntries.map { $0.timestamp }
        case .all(let goals, let habits):
            let goalEntries = goals.flatMap { goal in
                goal.journalEntries.map { $0.timestamp } +
                goal.relatedHabits.flatMap { $0.journalEntries.map { $0.timestamp } }
            }
            let habitEntries = habits.flatMap { $0.journalEntries.map { $0.timestamp } }
            return Array(Set(goalEntries + habitEntries))
        }
    }

    private func getDaysWorked() -> Int {
        switch item {
        case .goal(let goal): return goal.daysWorked
        case .habit(let habit): return habit.daysWorked
        case .all(_, _):
            return JournalAnalytics.daysWorked(getEntries())
        }
    }

    private func getTotalEntries() -> Int {
        switch item {
        case .goal(let goal):
            return goal.journalEntries.count + goal.relatedHabits.flatMap { $0.journalEntries }.count
        case .habit(let habit):
            return habit.journalEntries.count
        case .all(let goals, let habits):
            let goalEntries = goals.flatMap { goal in
                goal.journalEntries.count + goal.relatedHabits.flatMap { $0.journalEntries }.count
            }.reduce(0, +)
            let habitEntries = habits.flatMap { $0.journalEntries }.count
            return goalEntries + habitEntries
        }
    }

    private func getEntriesForSelectedYear() -> [Date] {
        let entries = getEntries()
        return entries.filter { entry in
            Calendar.current.component(.year, from: entry) == calendarViewModel.selectedYear
        }
    }

    private func getDaysWorkedInYear() -> Int {
        JournalAnalytics.daysWorked(getEntriesForSelectedYear())
    }

    private func getYearConsistencyRate() -> Int {
        let daysInYear = Calendar.current.isDate(calendarViewModel.selectedYearStartDate, equalTo: Date(), toGranularity: .year) ?
            Calendar.current.ordinality(of: .day, in: .year, for: Date())! :
            Calendar.current.range(of: .day, in: .year, for: calendarViewModel.selectedYearStartDate)?.count ?? 365
        return JournalAnalytics.consistencyRate(daysWorked: getDaysWorkedInYear(), totalDays: daysInYear)
    }

    private func getAllTimeDaysWorked() -> Int {
        JournalAnalytics.daysWorked(getEntries())
    }

    private func getAllTimeConsistencyRate() -> Int {
        let entries = getEntries()
        guard let firstEntry = entries.min(by: { $0 < $1 }) else { return 0 }
        let totalDays = Calendar.current.dateComponents([.day], from: firstEntry, to: Date()).day ?? 0
        guard totalDays > 0 else { return 0 }
        return JournalAnalytics.consistencyRate(daysWorked: getAllTimeDaysWorked(), totalDays: totalDays + 1)
    }

    private func getCurrentStreak() -> Int {
        JournalAnalytics.currentStreak(getEntries())
    }

    private func getLongestStreak() -> Int {
        JournalAnalytics.longestStreak(getEntries())
    }

    private func getPieChartColors(_ count: Int) -> [Color] {
        return (0..<count).map { index in
            Color.blue.opacity(0.3 + (Double(index) / Double(count)) * 0.6)
        }
    }

    private func getDayOfWeekBreakdown(entries: [Date]) -> [PieSlice] {
        var dayCount: [Int: Int] = [:]
        let days = Calendar.current.shortWeekdaySymbols
        entries.forEach { date in
            let weekday = Calendar.current.component(.weekday, from: date)
            dayCount[weekday, default: 0] += 1
        }
        
        let sortedData = dayCount.sorted { $0.key < $1.key }
        let colors = getPieChartColors(7)  // 7 days in a week
        
        return sortedData.enumerated().map { index, item in
            PieSlice(
                value: Double(item.value),
                color: colors[item.key - 1],
                label: days[item.key - 1]
            )
        }
    }

    private func getJournalEntrySourceBreakdown(goal: Goal) -> [PieSlice] {
        var sources: [(String, Int)] = []
        
        // Count goal's direct entries and habits
        let goalEntries = goal.journalEntries.count
        if goalEntries > 0 {
            sources.append((goal.title, goalEntries))
        }
        
        for habit in goal.relatedHabits {
            let habitEntries = habit.journalEntries.count
            if habitEntries > 0 {
                sources.append((habit.title, habitEntries))
            }
        }
        
        let colors = getPieChartColors(sources.count)
        
        return sources.enumerated().map { index, source in
            PieSlice(
                value: Double(source.1),
                color: colors[index],
                label: source.0
            )
        }
    }

    private func getDaysWorked(for timeRange: TimeRange) -> Int {
        JournalAnalytics.daysWorked(getFilteredEntries(for: timeRange))
    }

    private func getConsistencyRate(for timeRange: TimeRange) -> Int {
        JournalAnalytics.consistencyRate(daysWorked: getDaysWorked(for: timeRange), totalDays: getDaysInPeriod(for: timeRange))
    }
    
    private func getEntriesCount(for timeRange: TimeRange) -> Int {
        getFilteredEntries(for: timeRange).count
    }
    
    private func getFilteredEntries(for timeRange: TimeRange) -> [Date] {
        let allEntries = getEntries()
        let calendar = Calendar.current
        let now = Date()
        
        switch timeRange {
        case .year:
            let startDate = calendar.date(byAdding: .weekOfYear, value: -52, to: now)!
            return allEntries.filter { $0 >= startDate && $0 <= now }
        case .lastMonth:
            let startDate = calendar.date(byAdding: .weekOfYear, value: -4, to: now)!
            return allEntries.filter { $0 >= startDate && $0 <= now }
        case .last3Months:
            let startDate = calendar.date(byAdding: .weekOfYear, value: -12, to: now)!
            return allEntries.filter { $0 >= startDate && $0 <= now }
        case .last6Months:
            let startDate = calendar.date(byAdding: .weekOfYear, value: -24, to: now)!
            return allEntries.filter { $0 >= startDate && $0 <= now }
        case .allTime:
            return allEntries
        }
    }
    
    private func getDaysInPeriod(for timeRange: TimeRange) -> Int {
        let calendar = Calendar.current
        let now = Date()
        
        switch timeRange {
        case .year:
            return 7 * 52  // 52 weeks
        case .lastMonth:
            return 7 * 4   // 4 weeks
        case .last3Months:
            return 7 * 12  // 12 weeks
        case .last6Months:
            return 7 * 24  // 24 weeks
        case .allTime:
            guard let firstEntry = getEntries().min() else { return 0 }
            return calendar.dateComponents([.day], from: firstEntry, to: now).day ?? 0
        }
    }

    private func getOverallJournalEntryBreakdown(goals: [Goal], habits: [Habit], timeRange: TimeRange) -> [PieSlice] {
        var sources: [(String, Int)] = []
        
        // Add goals and their entries
        for goal in goals {
            let entries = goal.journalEntries
                .filter { entry in
                    isEntry(entry.timestamp, inTimeRange: timeRange)
                }
                .count
            if entries > 0 {
                sources.append((goal.title, entries))
            }
        }
        
        // Add habits and their entries
        for habit in habits {
            let entries = habit.journalEntries
                .filter { entry in
                    isEntry(entry.timestamp, inTimeRange: timeRange)
                }
                .count
            if entries > 0 {
                sources.append((habit.title, entries))
            }
        }
        
        // Sort by entry count to show most active items first
        sources.sort { $0.1 > $1.1 }
        
        let colors = getPieChartColors(sources.count)
        
        return sources.enumerated().map { index, source in
            PieSlice(
                value: Double(source.1),
                color: colors[index],
                label: source.0
            )
        }
    }

    private func isEntry(_ date: Date, inTimeRange timeRange: TimeRange) -> Bool {
        let calendar = Calendar.current
        let now = Date()
        
        switch timeRange {
        case .year:
            return calendar.component(.year, from: date) == calendarViewModel.selectedYear
        case .lastMonth:
            let startDate = calendar.date(byAdding: .month, value: -1, to: now)!
            return date >= startDate
        case .last3Months:
            let startDate = calendar.date(byAdding: .month, value: -3, to: now)!
            return date >= startDate
        case .last6Months:
            let startDate = calendar.date(byAdding: .month, value: -6, to: now)!
            return date >= startDate
        case .allTime:
            return true
        }
    }
}

extension StatisticsItem {
    var isNavigable: Bool {
        switch self {
        case .goal, .habit: return true
        case .all: return false
        }
    }
}

struct StatRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
            Spacer()
            Text(value)
                .font(.subheadline)
                .bold()
        }
        .padding(.vertical, 2)
    }
}
