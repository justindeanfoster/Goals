import SwiftUI
import SwiftData

struct FolderView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var folder: Folder
    @State private var selectedGoal: Goal?
    @State private var selectedHabit: Habit?
    @State private var goalToDelete: Goal?
    @State private var habitToDelete: Habit?
    @State private var journalEntryTarget: JournalEntryTarget?
    @State private var showEditForm = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if folder.folderType == .goals || folder.folderType == .custom {
                    ForEach(folder.goals) { goal in
                        goalRow(goal)
                            .padding(.horizontal)
                    }
                }

                if folder.folderType == .habits || folder.folderType == .custom {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                        ForEach(folder.habits) { habit in
                            habitCell(habit)
                        }
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.vertical)
        }
        .navigationTitle(folder.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(folder.name)
                    .font(.title2)
                    .fontWeight(.bold)
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                Button { showEditForm = true } label: {
                    Image(systemName: "pencil")
                }
            }
        }
        .background(Color(UIColor.systemBackground))
        .sheet(isPresented: $showEditForm) { EditFolderForm(folder: folder) }
        .sheet(item: $selectedGoal) { goal in EditGoalForm(goal: goal) }
        .sheet(item: $selectedHabit) { habit in EditHabitForm(habit: habit) }
        .sheet(item: $journalEntryTarget) { target in
            journalEntrySheet(target: target)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        .alert("Delete Goal", isPresented: .constant(goalToDelete != nil)) {
            Button("Cancel", role: .cancel) { goalToDelete = nil }
            Button("Delete", role: .destructive) {
                if let goal = goalToDelete { safelyDeleteGoal(goal) }
                goalToDelete = nil
            }
        }
        .alert("Delete Habit", isPresented: .constant(habitToDelete != nil)) {
            Button("Cancel", role: .cancel) { habitToDelete = nil }
            Button("Delete", role: .destructive) {
                if let habit = habitToDelete { safelyDeleteHabit(habit) }
                habitToDelete = nil
            }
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
            Button { journalEntryTarget = .habit(habit) } label: { Label("Add Journal Entry", systemImage: "square.and.pencil") }
            Button { selectedHabit = habit } label: { Label("Edit Habit", systemImage: "pencil") }
            Button { habitToDelete = habit } label: { Label("Delete Habit", systemImage: "trash") }
        }
    }

    @ViewBuilder
    private func journalEntrySheet(target: JournalEntryTarget) -> some View {
        switch target {
        case .goal(let goal): AddJournalEntryForm(goal: goal, habit: nil)
        case .habit(let habit): AddJournalEntryForm(goal: nil, habit: habit)
        }
    }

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
