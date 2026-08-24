import SwiftUI
import SwiftData

struct CreateFolderForm: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) var dismiss
    let folderType: FolderType
    @Query var allGoals: [Goal]
    @Query var allHabits: [Habit]

    @State private var folderName: String = ""
    @State private var selectedIcon: String = "folder.fill"
    @State private var selectedColorName: String = "orange"
    @State private var selectedColor: Color = .orange
    @State private var selectedItems: Set<String> = []

    let iconOptions = ["folder.fill", "folder", "books.vertical.fill", "bag.fill", "star.fill"]
    let colorOptions: [(String, Color)] = [
        ("Red", .red), ("Orange", .orange), ("Yellow", .yellow),
        ("Green", .green), ("Blue", .blue), ("Purple", .purple), ("Pink", .pink)
    ]

    var body: some View {
        NavigationStack {
            Form {
                Section("Folder Details") {
                    TextField("Folder Name", text: $folderName)

                    Picker("Icon", selection: $selectedIcon) {
                        ForEach(iconOptions, id: \.self) { icon in
                            HStack {
                                Image(systemName: icon)
                                Text(icon)
                            }
                            .tag(icon)
                        }
                    }

                    Picker("Color", selection: $selectedColor) {
                        ForEach(colorOptions, id: \.0) { colorName, color in
                            HStack {
                                Image(systemName: "circle.fill").foregroundColor(color)
                                Text(colorName)
                            }
                            .tag(color)
                        }
                    }
                    .onChange(of: selectedColor) { _, newValue in
                        if let match = colorOptions.first(where: { $0.1 == newValue }) {
                            selectedColorName = match.0.lowercased()
                        }
                    }
                }

                if folderType == .goals {
                    Section("Add Goals") {
                        if allGoals.isEmpty {
                            Text("No goals available").foregroundColor(.gray)
                        } else {
                            ForEach(allGoals) { goal in
                                let isSelected = selectedItems.contains(goal.id.uuidString)
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(goal.title)
                                        if let existing = goal.folder {
                                            Text("in \(existing.name)")
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                        }
                                    }
                                    Spacer()
                                    Button {
                                        if isSelected { selectedItems.remove(goal.id.uuidString) }
                                        else { selectedItems.insert(goal.id.uuidString) }
                                    } label: {
                                        Text(isSelected ? "Unadd" : "Add")
                                            .font(.caption)
                                            .fontWeight(.semibold)
                                            .foregroundColor(.white)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 5)
                                            .background(isSelected ? Theme.success : Theme.accent)
                                            .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                } else if folderType == .habits {
                    Section("Add Habits") {
                        if allHabits.isEmpty {
                            Text("No habits available").foregroundColor(.gray)
                        } else {
                            ForEach(allHabits) { habit in
                                let isSelected = selectedItems.contains(habit.id.uuidString)
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(habit.title)
                                        if let existing = habit.folder {
                                            Text("in \(existing.name)")
                                                .font(.caption)
                                                .foregroundColor(.secondary)
                                        }
                                    }
                                    Spacer()
                                    Button {
                                        if isSelected { selectedItems.remove(habit.id.uuidString) }
                                        else { selectedItems.insert(habit.id.uuidString) }
                                    } label: {
                                        Text(isSelected ? "Unadd" : "Add")
                                            .font(.caption)
                                            .fontWeight(.semibold)
                                            .foregroundColor(.white)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 5)
                                            .background(isSelected ? Theme.success : Theme.accent)
                                            .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Create Folder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Create Folder")
                        .font(.title2)
                        .fontWeight(.bold)
                }
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Create") { createFolder() }
                        .disabled(folderName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func createFolder() {
        let folder = Folder(
            name: folderName,
            icon: selectedIcon,
            iconColor: selectedColorName,
            folderType: folderType
        )
        modelContext.insert(folder)

        // Assigning goal.folder / habit.folder automatically enforces singular parenthood —
        // SwiftData removes the item from its previous folder when the inverse is updated.
        if folderType == .goals {
            for goal in allGoals where selectedItems.contains(goal.id.uuidString) {
                goal.folder = folder
            }
        } else if folderType == .habits {
            for habit in allHabits where selectedItems.contains(habit.id.uuidString) {
                habit.folder = folder
            }
        }

        try? modelContext.save()
        dismiss()
    }
}

#Preview {
    CreateFolderForm(folderType: .goals)
}
