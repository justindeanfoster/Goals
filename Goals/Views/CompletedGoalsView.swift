import SwiftUI
import SwiftData

struct CompletedGoalsView: View {
    @Environment(\.modelContext) private var modelContext
    let completedGoals: [Goal]
    @State private var selectedGoal: Goal?
    @State private var goalToDelete: Goal?
    @State private var journalEntryTarget: Goal?

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                ForEach(completedGoals) { goal in
                    goalRow(goal)
                        .padding(.horizontal)
                }
            }
            .padding(.vertical)
        }
        .navigationTitle("Completed Goals")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("Completed Goals")
                    .font(.title2)
                    .fontWeight(.bold)
            }
        }
        .background(Color(UIColor.systemBackground))
        .sheet(item: $selectedGoal) { goal in EditGoalForm(goal: goal) }
        .sheet(item: $journalEntryTarget) { goal in
            AddJournalEntryForm(goal: goal, habit: nil)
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
    }

    private func goalRow(_ goal: Goal) -> some View {
        NavigationLink(destination: GoalDetailView(goal: goal)) {
            VStack(alignment: .leading) {
                HStack {
                    Text(goal.title)
                        .font(.headline)
                        .foregroundColor(.primary)
                    Spacer()
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundColor(.green)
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
                        let hasEntry = goal.journalEntries.contains(where: { Calendar.current.isDate($0.timestamp, inSameDayAs: date) })
                        RoundedRectangle(cornerRadius: 2)
                            .fill(hasEntry ? Color.green : Color.gray)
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
                    .stroke(Color.green, lineWidth: 2)
            )
        }
        .contextMenu {
            Button { journalEntryTarget = goal } label: { Label("Add Journal Entry", systemImage: "square.and.pencil") }
            Button { selectedGoal = goal } label: { Label("Edit Goal", systemImage: "pencil") }
            Button { goalToDelete = goal } label: { Label("Delete Goal", systemImage: "trash") }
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
}
