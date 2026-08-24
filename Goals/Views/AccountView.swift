import SwiftUI
import SwiftData

struct AccountView: View {
    let goals: [Goal]
    let habits: [Habit]
    @StateObject private var calendarViewModel = CalendarViewModel()
    @State private var selectedTimeRange: TimeRange = .allTime
    
    private var allEntries: [Date] {
        let goalEntries = goals.flatMap { goal in 
            goal.journalEntries.map { $0.timestamp } + 
            goal.relatedHabits.flatMap { $0.journalEntries.map { $0.timestamp } }
        }
        let habitEntries = habits.flatMap { $0.journalEntries.map { $0.timestamp } }
        return Array(Set(goalEntries + habitEntries))
    }
    
    private var getAllTimeDaysWorked: Int {
        JournalAnalytics.daysWorked(allEntries)
    }

    private var getCurrentStreak: Int {
        JournalAnalytics.currentStreak(allEntries)
    }

    private var getLongestStreak: Int {
        JournalAnalytics.longestStreak(allEntries)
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
            guard let firstEntry = allEntries.min() else { return 0 }
            return calendar.dateComponents([.day], from: firstEntry, to: now).day ?? 0
        }
    }
    
    private var totalGoals: Int {
        goals.count
    }
    
    private var completedGoals: Int {
        goals.filter { $0.isCompleted }.count
    }
    
    private var completionRate: Int {
        guard totalGoals > 0 else { return 0 }
        return Int((Double(completedGoals) / Double(totalGoals)) * 100)
    }
    
    private var upcomingDeadlines: Int {
        let now = Date()
        return goals.filter { goal in
            !goal.isCompleted && goal.deadline > now
        }.count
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
    
    private func getOverallJournalEntryBreakdown() -> [PieSlice] {
        var sources: [(String, Int)] = []
        
        // Add goals and their entries
        for goal in goals {
            let entries = goal.journalEntries
                .filter { entry in
                    isEntry(entry.timestamp, inTimeRange: selectedTimeRange)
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
                    isEntry(entry.timestamp, inTimeRange: selectedTimeRange)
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

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Title
                Text("Overall Statistics")
                    .font(.title2)
                    .bold()
                    .frame(maxWidth: .infinity, alignment: .leading)
                
                // Year Grid
                yearGridSection
                
                // Histogram Section
                histogramSection
                
                // Completed Goals Section
                completedGoalsSection
                
                // Statistics Section with Time Range Picker
                statisticsSection
                
                // Pie Charts Section
                pieChartsSection
            }
            .padding()
        }
    }
    
    private var completedGoalsSection: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            StatisticCardView(value: "\(completedGoals)", label: "Completed Goals")
            StatisticCardView(value: "\(completionRate)%", label: "Completion Rate")
            StatisticCardView(value: "\(upcomingDeadlines)", label: "Upcoming Deadlines")
            StatisticCardView(value: "\(totalGoals)", label: "Total Goals")
        }
        .padding()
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
                entries: allEntries.filter { Calendar.current.component(.year, from: $0) == calendarViewModel.selectedYear },
                calendarViewModel: calendarViewModel
            )
        }
        .cardStyle()
    }

    private var statisticsSection: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            switch selectedTimeRange {
            case .year:
                StatisticCardView(value: "\(getDaysWorked(for: .year))", label: "Days Active This Year")
                StatisticCardView(value: "\(getConsistencyRate(for: .year))%", label: "Year Consistency Rate")
            case .allTime:
                StatisticCardView(value: "\(getAllTimeDaysWorked)", label: "Days Active (All Time)")
                StatisticCardView(value: "\(getConsistencyRate(for: .allTime))%", label: "Overall Consistency")
            default:
                StatisticCardView(value: "\(getDaysWorked(for: selectedTimeRange))", label: "Days Active")
                StatisticCardView(value: "\(getConsistencyRate(for: selectedTimeRange))%", label: "Consistency Rate")
            }
            
            StatisticCardView(value: "\(getCurrentStreak)", label: "Current Streak")
            StatisticCardView(value: "\(getLongestStreak)", label: "Longest Streak")
            StatisticCardView(value: "\(getEntriesCount(for: selectedTimeRange))", label: "Total Entries")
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
                    timeRange: selectedTimeRange),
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
                VStack(alignment: .leading) {
                    Text("Entry Distribution")
                        .font(.headline)
                        .padding(.horizontal)
                    PieChartView(
                        slices: getOverallJournalEntryBreakdown(),
                        title: "",
                        alignment: .left
                    )
                }
                .cardStyle()

                VStack(alignment: .leading) {
                    Text("Activity by Day")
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
}
