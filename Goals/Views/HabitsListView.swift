import SwiftUI
import SwiftData

struct HabitsListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query var habits: [Habit]
    @Query var folders: [Folder]
    @State private var showingAddHabitForm = false
    @State private var showCreateFolderForm = false
    @State private var selectedHabit: Habit?
    @State private var showEditHabitForm = false
    @State private var habitToDelete: Habit?
    @State private var journalEntryTarget: JournalEntryTarget?
    @State private var folderToEdit: Folder?
    @State private var folderToDelete: Folder?
    var isEmbedded: Bool = false

    var body: some View {
        Group {
            if isEmbedded {
                habitsList
            } else {
                NavigationView {
                    habitsList
                        .navigationTitle("Habits")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .principal) {
                                Text("Habits")
                                    .font(.title2)
                                    .fontWeight(.bold)
                            }
                            ToolbarItem(placement: .navigationBarLeading) {
                                NavigationLink(destination: AccountView(goals: [], habits: habits)) {
                                    Image(systemName: "person.circle")
                                        .font(.title2)
                                }
                            }
                            ToolbarItem(placement: .navigationBarTrailing) {
                                Menu {
                                    Button(action: { showingAddHabitForm = true }) {
                                        Label("Add Habit", systemImage: "plus")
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
        .sheet(isPresented: $showingAddHabitForm) { AddHabitForm() }
        .sheet(isPresented: $showCreateFolderForm) { CreateFolderForm(folderType: .habits) }
        .sheet(item: $selectedHabit) { habit in EditHabitForm(habit: habit) }
        .sheet(item: $folderToEdit) { folder in EditFolderForm(folder: folder) }
        .sheet(item: $journalEntryTarget) { target in
            journalEntrySheet(target: target)
                .presentationDetents([.medium])
                .presentationDragIndicator(.visible)
        }
        .alert("Delete Habit", isPresented: .constant(habitToDelete != nil), actions: {
            Button("Cancel", role: .cancel) { habitToDelete = nil }
            Button("Delete", role: .destructive) {
                if let habit = habitToDelete { safelyDeleteHabit(habit) }
                habitToDelete = nil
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
            Button("Delete Folder and All Habits", role: .destructive) {
                if let folder = folderToDelete { deleteFolderAndContents(folder) }
                folderToDelete = nil
            }
            Button("Cancel", role: .cancel) { folderToDelete = nil }
        } message: {
            Text("\"Delete Folder Only\" moves its habits back to the main list.")
        }
        .background(Color(UIColor.systemBackground))
    }

    private var habitsList: some View {
        ScrollView {
            VStack(spacing: 16) {
                let customFolders = folders.filter { $0.folderType == .habits }

                // Folders grid
                if !customFolders.isEmpty {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                        ForEach(customFolders) { folder in
                            NavigationLink(destination: FolderView(folder: folder)) {
                                FolderCardView(
                                    folderName: folder.name,
                                    icon: folder.icon,
                                    iconColor: colorFromString(folder.iconColor),
                                    itemCount: folder.habits.count,
                                    itemLabel: "habit"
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
                    }
                    .padding(.horizontal)
                }

                // Show only unassigned habits in grid
                let unassignedHabits = habits.filter { $0.folder == nil }
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 16) {
                    ForEach(unassignedHabits) { habit in
                        habitCell(habit)
                    }
                }
                .padding(.horizontal)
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
            Button(action: { showingAddHabitForm = true }) {
                Image(systemName: "plus")
            }
        }
    }

    // MARK: - Helpers

    private func safelyDeleteHabit(_ habit: Habit) {
        habit.journalEntries.forEach { modelContext.delete($0) }
        habit.goalRelations.forEach { modelContext.delete($0) }
        habit.journalEntries.removeAll()
        habit.goalRelations.removeAll()
        modelContext.delete(habit)
    }

    private func deleteFolderAndContents(_ folder: Folder) {
        let habitsSnapshot = folder.habits
        for habit in habitsSnapshot { safelyDeleteHabit(habit) }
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
