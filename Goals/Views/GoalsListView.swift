import SwiftUI
import SwiftData

struct GoalsListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var goals: [Goal]
    @Query private var habits: [Habit]
    @Query private var folders: [Folder]
    @State private var showAddGoalForm = false
    @State private var showCreateFolderForm = false
    @State private var selectedGoal: Goal?
    @State private var showEditGoalForm = false
    @State private var goalToDelete: Goal?
    @State private var journalEntryTarget: JournalEntryTarget?
    @State private var folderToEdit: Folder?
    @State private var folderToDelete: Folder?
    var isEmbedded: Bool = false

    var body: some View {
        Group {
            if isEmbedded {
                goalsList
            } else {
                NavigationView {
                    goalsList
                        .navigationTitle("Goals")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .principal) {
                                Text("Goals")
                                    .font(.title2)
                                    .fontWeight(.bold)
                            }
                            ToolbarItem(placement: .navigationBarLeading) {
                                NavigationLink(destination: AccountView(goals: goals, habits: habits)) {
                                    Image(systemName: "person.circle")
                                        .font(.title2)
                                }
                            }
                            ToolbarItem(placement: .navigationBarTrailing) {
                                Menu {
                                    Button(action: { showAddGoalForm = true }) {
                                        Label("Add Goal", systemImage: "plus")
                                    }
                                    Button(action: { showCreateFolderForm = true }) {
                                        Label("Create Folder", systemImage: "folder.badge.plus")
                                    }
                                } label: {
                                    Image(systemName: "plus")
                                }
                            }
                        }
                }
            }
        }
        .sheet(isPresented: $showAddGoalForm) { AddGoalForm() }
        .sheet(isPresented: $showCreateFolderForm) { CreateFolderForm(folderType: .goals) }
        .sheet(item: $selectedGoal) { goal in EditGoalForm(goal: goal) }
        .sheet(item: $folderToEdit) { folder in EditFolderForm(folder: folder) }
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
        .confirmationDialog(
            "Delete \"\(folderToDelete?.name ?? "Folder")\"",
            isPresented: Binding(get: { folderToDelete != nil }, set: { if !$0 { folderToDelete = nil } }),
            titleVisibility: .visible
        ) {
            Button("Delete Folder Only", role: .destructive) {
                if let folder = folderToDelete { modelContext.delete(folder) }
                folderToDelete = nil
            }
            Button("Delete Folder and All Goals", role: .destructive) {
                if let folder = folderToDelete { deleteFolderAndContents(folder) }
                folderToDelete = nil
            }
            Button("Cancel", role: .cancel) { folderToDelete = nil }
        } message: {
            Text("\"Delete Folder Only\" moves its goals back to the main list.")
        }
        .background(Color(UIColor.systemBackground))
    }

    private var goalsList: some View {
        ScrollView {
            VStack(spacing: 16) {
                let completedGoals = goals.filter { $0.isCompleted }
                let activeGoals = goals.filter { !$0.isCompleted && $0.folder == nil }
                let customFolders = folders.filter { $0.folderType == .goals }

                // Folders grid
                if !customFolders.isEmpty || !completedGoals.isEmpty {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                        ForEach(customFolders) { folder in
                            NavigationLink(destination: FolderView(folder: folder)) {
                                FolderCardView(
                                    folderName: folder.name,
                                    icon: folder.icon,
                                    iconColor: colorFromString(folder.iconColor),
                                    itemCount: folder.goals.count,
                                    itemLabel: "goal"
                                )
                            }
                            .contextMenu {
                                Button { folderToEdit = folder } label: {
                                    Label("Edit Folder", systemImage: "pencil")
                                }
                                Button(role: .destructive) { folderToDelete = folder } label: {
                                    Label("Delete Folder", systemImage: "trash")
                                }
                            }
                        }
                        if !completedGoals.isEmpty {
                            NavigationLink(destination: CompletedGoalsView(completedGoals: completedGoals)) {
                                FolderCardView(
                                    folderName: "Completed Goals",
                                    icon: "folder.fill",
                                    iconColor: .green,
                                    itemCount: completedGoals.count,
                                    itemLabel: "goal"
                                )
                            }
                        }
                    }
                    .padding(.horizontal)
                }

                // Show unassigned active goals
                ForEach(activeGoals) { goal in
                    goalRow(goal)
                        .padding(.horizontal)
                }
            }
            .padding(.vertical)
        }
    }
    
    private func colorFromString(_ colorString: String) -> Color {
        switch colorString.lowercased() {
        case "red": return .red
        case "orange": return .orange
        case "yellow": return .yellow
        case "green": return .green
        case "blue": return .blue
        case "purple": return .purple
        case "pink": return .pink
        default: return .orange
        }
    }

    // MARK: - Row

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

    // MARK: - Toolbar

    private var addButton: some ToolbarContent {
        ToolbarItem(placement: .navigationBarTrailing) {
            Button(action: { showAddGoalForm = true }) {
                Image(systemName: "plus")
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

    private func deleteFolderAndContents(_ folder: Folder) {
        let goalsSnapshot = folder.goals
        for goal in goalsSnapshot { safelyDeleteGoal(goal) }
        modelContext.delete(folder)
    }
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
