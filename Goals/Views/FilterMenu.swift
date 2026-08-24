import SwiftUI

struct FilterMenu: View {
    @ObservedObject var viewModel: CalendarViewModel
    let goals: [Goal]
    let habits: [Habit]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Goals Section
            VStack(alignment: .leading, spacing: 12) {
                Text("Goals")
                    .font(.headline)
                    .foregroundColor(.primary)
                
                VStack(spacing: 8) {
                    ForEach(goals) { goal in
                        filterItemRow(
                            title: goal.title,
                            isSelected: viewModel.selectedGoals.contains(goal.id),
                            onTap: {
                                if viewModel.selectedGoals.contains(goal.id) {
                                    viewModel.selectedGoals.remove(goal.id)
                                } else {
                                    viewModel.selectedGoals.insert(goal.id)
                                }
                            }
                        )
                    }
                }
            }
            
            Divider()
            
            // Habits Section
            VStack(alignment: .leading, spacing: 12) {
                Text("Habits")
                    .font(.headline)
                    .foregroundColor(.primary)
                
                VStack(spacing: 8) {
                    ForEach(habits) { habit in
                        filterItemRow(
                            title: habit.title,
                            isSelected: viewModel.selectedHabits.contains(habit.id),
                            onTap: {
                                if viewModel.selectedHabits.contains(habit.id) {
                                    viewModel.selectedHabits.remove(habit.id)
                                } else {
                                    viewModel.selectedHabits.insert(habit.id)
                                }
                            }
                        )
                    }
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private func filterItemRow(title: String, isSelected: Bool, onTap: @escaping () -> Void) -> some View {
        HStack(spacing: 12) {
            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                .font(.title3)
                .foregroundColor(isSelected ? .blue : .gray)
            
            Text(title)
                .font(.subheadline)
                .foregroundColor(.primary)
                .lineLimit(2)
            
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color(.systemGray6))
        .cornerRadius(8)
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
    }
}
