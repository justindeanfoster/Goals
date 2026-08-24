import SwiftUI
import SwiftData

struct StatisticsListView: View {
    @Query private var goals: [Goal]
    @Query private var habits: [Habit]
    @StateObject private var calendarViewModel = CalendarViewModel()
    @State private var selectedTab = Tab.hog
    
    private var completedGoalsCount: Int {
        goals.filter { $0.isCompleted }.count
    }
    
    private var totalMilestonesCompleted: Int {
        let goalMilestones = goals.flatMap { $0.milestones }.filter { $0.isCompleted }.count
        let habitMilestones = habits.flatMap { $0.milestones }.filter { $0.isCompleted }.count
        return goalMilestones + habitMilestones
    }
    
    private var goalCompletionRate: Int {
        guard !goals.isEmpty else { return 0 }
        return Int((Double(completedGoalsCount) / Double(goals.count)) * 100)
    }
    
    private var mostActiveHabit: Habit? {
        habits.max(by: { $0.daysWorked < $1.daysWorked })
    }
    
    private var totalJournalEntries: Int {
        let goalEntries = goals.flatMap { $0.journalEntries }.count
        let habitEntries = habits.flatMap { $0.journalEntries }.count
        return goalEntries + habitEntries
    }
    
    private var allTimestamps: [Date] {
        goals.flatMap { $0.journalEntries.map { $0.timestamp } } + habits.flatMap { $0.journalEntries.map { $0.timestamp } }
    }

    private var longestStreak: Int {
        JournalAnalytics.longestStreak(allTimestamps)
    }
    
    private var overallMilestoneCompletionRate: Int {
        let totalGoalMilestones = goals.flatMap { $0.milestones }.count
        let totalHabitMilestones = habits.flatMap { $0.milestones }.count
        let totalMilestones = totalGoalMilestones + totalHabitMilestones
        
        guard totalMilestones > 0 else { return 0 }
        
        return Int((Double(totalMilestonesCompleted) / Double(totalMilestones)) * 100)
    }
    
    private var mostProductiveDay: String {
        JournalAnalytics.mostProductiveWeekday(allTimestamps)
    }
    
    enum Tab {
        case goals, hog, habits
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Tab Selection
                SegmentedTabBar(
                    items: [
                        SegmentedTabBarItem(Tab.goals, title: "Goals", icon: "target"),
                        SegmentedTabBarItem(Tab.hog, title: "HoG", icon: "checkmark.circle"),
                        SegmentedTabBarItem(Tab.habits, title: "Habits", icon: "repeat")
                    ],
                    selection: $selectedTab
                )
                .padding(.horizontal)
                .padding(.vertical, 8)
                
                ScrollView {
                    VStack(spacing: 16) {
                        switch selectedTab {
                        case .hog:
                            GeneralStatisticsView(
                                goals: goals,
                                habits: habits
                            )
                            .padding(.horizontal)
                            
                            progressMetricsSection
                            
                        case .goals:
                            ForEach(goals) { goal in
                                statisticsCard(for: goal)
                            }
                            
                        case .habits:
                            ForEach(habits) { habit in
                                statisticsCard(for: habit)
                            }
                        }
                    }
                    .padding(.vertical)
                }
            }
        }
    }
    
    private var progressMetricsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Progress Overview")
                .font(.title2)
                .bold()
                .padding(.horizontal)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                metricCard(title: "Goals Completed", value: "\(completedGoalsCount)")
                metricCard(title: "Milestones Done", value: "\(totalMilestonesCompleted)")
                metricCard(title: "Success Rate", value: "\(goalCompletionRate)%")
                
                if let habit = mostActiveHabit {
                    metricCard(title: "Top Habit", value: habit.title, isText: true)
                }
                
                metricCard(title: "Longest Streak", value: "\(longestStreak) Days")
                metricCard(title: "Journal Entries", value: "\(totalJournalEntries)")
                metricCard(title: "Milestone Rate", value: "\(overallMilestoneCompletionRate)%")
                metricCard(title: "Busiest Day", value: mostProductiveDay, isText: true)
            }
            .padding(.horizontal)
        }
    }
    
    private func metricCard(title: String, value: String, isText: Bool = false) -> some View {
        VStack(spacing: 8) {
            Text(title)
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            if isText {
                Text(value)
                    .font(.headline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .truncationMode(.tail)
            } else {
                Text(value)
                    .font(.title)
                    .bold()
                    .foregroundColor(.primary)
            }
        }
        .frame(maxWidth: .infinity)
        .cardStyle()
    }
    
    private func statisticsCard(for goal: Goal) -> some View {
        let gridEntries = Array(Set(goal.journalEntries.map { $0.timestamp } + goal.relatedHabits.flatMap { $0.journalEntries.map { $0.timestamp } }))
        return statisticsCard(
            title: goal.title,
            percent: consistencyPercent(daysWorked: goal.daysWorked, entries: gridEntries),
            days: goal.daysWorked,
            gridEntries: gridEntries,
            destination: StatisticsDetailView(item: .goal(goal)),
            itemType: "Goal",
            isCompleted: goal.isCompleted
        )
        .padding(.horizontal)
    }

    private func statisticsCard(for habit: Habit) -> some View {
        let gridEntries = habit.journalEntries.map { $0.timestamp }
        return statisticsCard(
            title: habit.title,
            percent: consistencyPercent(daysWorked: habit.daysWorked, entries: gridEntries),
            days: habit.daysWorked,
            gridEntries: gridEntries,
            destination: StatisticsDetailView(item: .habit(habit)),
            itemType: "Habit",
            isCompleted: false
        )
        .padding(.horizontal)
    }

    /// Days-active percentage measured against the item's own history (from its
    /// earliest journal entry to today) rather than a hardcoded 365-day year, so
    /// a goal that's only a few weeks old — or over a year old — reads correctly.
    private func consistencyPercent(daysWorked: Int, entries: [Date]) -> Int {
        guard let firstEntry = entries.min() else { return 0 }
        let totalDays = (Calendar.current.dateComponents([.day], from: firstEntry, to: Date()).day ?? 0) + 1
        return JournalAnalytics.consistencyRate(daysWorked: daysWorked, totalDays: totalDays)
    }

    private func statisticsCard<D: View>(title: String, percent: Int, days: Int, gridEntries: [Date], destination: D, itemType: String, isCompleted: Bool) -> some View {
        NavigationLink(destination: destination) {
            VStack(alignment: .leading, spacing: 8) {
                // Header section
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(title)
                            .font(.headline)
                            .foregroundColor(.primary)
                        HStack(spacing: 4) {
                            Image(systemName: itemType == "Goal" ? "target" : "repeat")
                                .font(.caption)
                            Text(itemType)
                                .font(.caption)
                        }
                        .foregroundColor(.secondary)
                    }
                    Spacer()
                    HStack {
                        VStack(alignment: .trailing) {
                            Text("\(percent)%")
                                .bold()
                                .foregroundColor(.primary)
                            Text("\(days) days")
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                        if isCompleted {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(Theme.success)
                                .font(.title3)
                        }
                    }
                }

                Divider()

                // Grid section
                HalfYearGridView(
                    entries: gridEntries,
                    calendarViewModel: calendarViewModel
                )
                .allowsHitTesting(false)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .cardStyle()
            .overlay(
                Group {
                    if isCompleted {
                        RoundedRectangle(cornerRadius: Theme.cardCornerRadius)
                            .stroke(Theme.success, lineWidth: 2)
                    }
                }
            )
        }
    }
}

