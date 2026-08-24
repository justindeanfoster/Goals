import SwiftUI
import SwiftData

struct CombinedTrackerView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var goals: [Goal]
    @Query private var habits: [Habit]
    
    // Tab selection
    @State private var selectedTab: Tab = .goals
    
    // Goal states
    @State private var showingAddGoalForm = false
    @State private var selectedGoal: Goal?
    @State private var showEditGoalForm = false
    @State private var goalToDelete: Goal?
    @State private var showCompletedGoals = false

    
    // Habit states
    @State private var showingAddHabitForm = false
    @State private var selectedHabit: Habit?
    @State private var showEditHabitForm = false
    @State private var habitToDelete: Habit?
    
    // Journal Entry states
    @State private var journalEntryTarget: JournalEntryTarget?
    
    var body: some View {
        NavigationView {
            ZStack {
                TabView(selection: $selectedTab) {
                    // Goals Tab
                    ScrollView {
                        VStack(spacing: 16) {
                            ForEach(goals.filter { showCompletedGoals || !$0.isCompleted }) { goal in
                                goalRow(goal)
                                    .padding(.horizontal)
                            }
                        }
                        .padding(.vertical)
                    }
                    .tabItem {
                        Label("Goals", systemImage: "target")
                    }
                    .tag(Tab.goals)
                    
                    // Habits Tab
                    ScrollView {
                        VStack(spacing: 16) {
                            LazyVGrid(columns: [
                                GridItem(.flexible()),
                                GridItem(.flexible())
                            ], spacing: 16) {
                                ForEach(habits) { habit in
                                    habitCell(habit)
                                }
                            }
                            .padding(.horizontal)
                        }
                        .padding(.vertical)
                    }
                    .tabItem {
                        Label("Habits", systemImage: "repeat")
                    }
                    .tag(Tab.habits)
                }
                
                // Floating Action Button
                VStack {
                    Spacer()
                    HStack {
                        Spacer()
                        Menu {
                            if selectedTab == .goals {
                                Button(action: { showingAddGoalForm = true }) {
                                    Label("New Goal", systemImage: "target")
                                }
                            } else {
                                Button(action: { showingAddHabitForm = true }) {
                                    Label("New Habit", systemImage: "repeat")
                                }
                            }
                        } label: {
                            Image(systemName: "plus")
                                .font(.title)
                                .foregroundColor(.white)
                                .frame(width: 56, height: 56)
                                .background(Color.blue)
                                .clipShape(Circle())
                                .shadow(radius: 4)
                        }
                        .padding()
                    }
                }
            }
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        if selectedTab == .goals {
                            Button(action: { showCompletedGoals.toggle() }) {
                                Label(showCompletedGoals ? "Hide Completed Goals" : "Show Completed Goals",
                                      systemImage: showCompletedGoals ? "eye.slash" : "eye")
                            }
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.title2)
                    }
                }
            }
            .sheet(isPresented: $showingAddGoalForm) { AddGoalForm() }
            .sheet(isPresented: $showingAddHabitForm) { AddHabitForm() }
            .sheet(item: $selectedGoal) { goal in EditGoalForm(goal: goal) }
            .sheet(item: $selectedHabit) { habit in EditHabitForm(habit: habit) }
            .sheet(item: $journalEntryTarget) { target in
                journalEntrySheet(target: target)
                    .presentationDetents([.medium])
                    .presentationDragIndicator(.visible)
            }
            .alert("Delete Goal", isPresented: .constant(goalToDelete != nil), actions: {
                Button("Cancel", role: .cancel) { goalToDelete = nil }
                Button("Delete", role: .destructive) {
                    if let goal = goalToDelete { safelyDeleteGoal(goal) }
                    goalToDelete = nil
                }
            })
            .alert("Delete Habit", isPresented: .constant(habitToDelete != nil), actions: {
                Button("Cancel", role: .cancel) { habitToDelete = nil }
                Button("Delete", role: .destructive) {
                    if let habit = habitToDelete { safelyDeleteHabit(habit) }
                    habitToDelete = nil
                }
            })
        }
    }
    
    private func header(_ title: String, action: @escaping () -> Void) -> some View {
        HStack {
            Text(title)
            Spacer()
            Button(action: action) {
                Image(systemName: "plus.circle.fill")
            }
        }
    }
    
    // MARK: - Generalized Journal Entry Sheet
    @ViewBuilder
    private func journalEntrySheet(target: JournalEntryTarget) -> some View {
        switch target {
        case .goal(let goal):
            AddJournalEntryForm(goal: goal, habit: nil)
        case .habit(let habit):
            AddJournalEntryForm(goal: nil, habit: habit)
        }
    }
    
    private func goalRow(_ goal: Goal) -> some View {
        NavigationLink(destination: GoalDetailView(goal: goal)) {
            VStack(alignment: .leading) {
                HStack {
                    Text(goal.title)
                        .font(.headline)
                        .foregroundColor(.primary)
                    if goal.isCompleted {
                        Spacer()
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    }
                }
                HStack {
                    Text("Days Worked: \(goal.daysWorked)")
                    Spacer()
                    Text("Days Remaining: \(goal.daysRemaining)")
                }
                .font(.caption)
                .foregroundColor(.gray)

                let currentWeekStart = Calendar.current.date(from: Calendar.current.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date()))!
                HStack(spacing: 2) {
                    ForEach(0..<7, id: \.self) { dayOffset in
                        let date = Calendar.current.date(byAdding: .day, value: dayOffset, to: currentWeekStart)!
                        let hasDirectEntry = goal.journalEntries.contains(where: { Calendar.current.isDate($0.timestamp, inSameDayAs: date) })
                        let hasHabitEntry = goal.relatedHabits.contains(where: { habit in
                            habit.journalEntries.contains(where: { Calendar.current.isDate($0.timestamp, inSameDayAs: date) })
                        })
                        RoundedRectangle(cornerRadius: 2)
                            .fill(hasDirectEntry || hasHabitEntry ? Color.green : Color.gray)
                            .frame(width: 10, height: 10)
                    }
                }
                .padding(.top, 4)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.systemGray6))
            .cornerRadius(10)
            .shadow(radius: 2, x: 0, y: 2)
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(goal.isCompleted ? Color.green : Color.clear, lineWidth: 2)
            )
        }
        .contextMenu {
            Button { journalEntryTarget = .goal(goal) } label: { Label("Add Journal Entry", systemImage: "square.and.pencil") }
            Button { selectedGoal = goal } label: { Label("Edit Goal", systemImage: "pencil") }
            Button { goalToDelete = goal } label: { Label("Delete Goal", systemImage: "trash") }
        }
    }


    
    // MARK: - Habit Cell
    private func habitCell(_ habit: Habit) -> some View {
        NavigationLink(destination: HabitDetailView(habit: habit)) {
            VStack(alignment: .leading) {
                Text(habit.title)
                    .font(.headline)
                    .foregroundColor(.primary)
                    .lineLimit(1)
                Text("Days: \(habit.daysWorked)")
                    .font(.caption)
                    .foregroundColor(.gray)
                let currentWeekStart = Calendar.current.date(from: Calendar.current.dateComponents([.yearForWeekOfYear, .weekOfYear], from: Date()))!
                HStack(spacing: 2) {
                    ForEach(0..<7, id: \.self) { dayOffset in
                        let date = Calendar.current.date(byAdding: .day, value: dayOffset, to: currentWeekStart)!
                        RoundedRectangle(cornerRadius: 2)
                            .fill(habit.journalEntries.contains(where: { Calendar.current.isDate($0.timestamp, inSameDayAs: date) }) ? Color.green : Color.gray)
                            .frame(width: 6, height: 6)
                    }
                }
                .padding(.top, 4)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.systemGray6))
            .cornerRadius(10)
            .shadow(radius: 2, x: 0, y: 2)
        }
        .contextMenu {
            Button(action: {
                journalEntryTarget = .habit(habit)
            }) {
                Label("Add Journal Entry", systemImage: "square.and.pencil")
            }
            Button(action: { selectedHabit = habit }) {
                Label("Edit Habit", systemImage: "pencil")
            }
            Button(action: { habitToDelete = habit }) {
                Label("Delete Habit", systemImage: "trash")
            }
        }
    }
    
    // MARK: - Helpers

    private func safelyDeleteGoal(_ goal: Goal) {
        let relations = goal.habitRelations
        goal.habitRelations.removeAll()
        for relation in relations {
            if let habit = relation.habit {
                habit.goalRelations.removeAll { $0.id == relation.id }
            }
            modelContext.delete(relation)
        }
        modelContext.delete(goal)
    }
    
    private func safelyDeleteHabit(_ habit: Habit) {
        habit.journalEntries.forEach { modelContext.delete($0) }
        habit.goalRelations.forEach { modelContext.delete($0) }
        habit.journalEntries.removeAll()
        habit.goalRelations.removeAll()
        modelContext.delete(habit)
    }
}

// MARK: - Tab Enum

private enum Tab {
    case goals
    case habits
}

// MARK: - JournalEntryTarget Enum

private enum JournalEntryTarget: Identifiable {
    case goal(Goal)
    case habit(Habit)

    var id: String {
        switch self {
        case .goal(let goal): return "goal-\(goal.id.uuidString)"
        case .habit(let habit): return "habit-\(habit.id.uuidString)"
        }
    }
}
