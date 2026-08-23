import SwiftUI
import SwiftData

struct EditFolderForm: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) var dismiss
    @Bindable var folder: Folder
    @Query var allGoals: [Goal]
    @Query var allHabits: [Habit]

    @State private var folderName: String
    @State private var selectedIcon: String
    @State private var selectedColor: Color
    @State private var selectedColorName: String
    @State private var selectedItems: Set<String>

    let iconOptions = ["folder.fill", "folder", "books.vertical.fill", "bag.fill", "star.fill"]
    let colorOptions: [(String, Color)] = [
        ("Red", .red), ("Orange", .orange), ("Yellow", .yellow),
        ("Green", .green), ("Blue", .blue), ("Purple", .purple), ("Pink", .pink)
    ]

    init(folder: Folder) {
        self.folder = folder
        _folderName = State(initialValue: folder.name)
        _selectedIcon = State(initialValue: folder.icon)
        _selectedColorName = State(initialValue: folder.iconColor)

        let color: Color
        switch folder.iconColor.lowercased() {
        case "red": color = .red
        case "yellow": color = .yellow
        case "green": color = .green
        case "blue": color = .blue
        case "purple": color = .purple
        case "pink": color = .pink
        default: color = .orange
        }
        _selectedColor = State(initialValue: color)

        if folder.folderType == .goals {
            _selectedItems = State(initialValue: Set(folder.goals.map { $0.id.uuidString }))
        } else {
            _selectedItems = State(initialValue: Set(folder.habits.map { $0.id.uuidString }))
        }
    }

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

                if folder.folderType == .goals {
                    Section("Goals") {
                        if allGoals.isEmpty {
                            Text("No goals available").foregroundColor(.gray)
                        } else {
                            ForEach(allGoals) { goal in
                                let isSelected = selectedItems.contains(goal.id.uuidString)
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(goal.title)
                                        if let other = goal.folder, other.persistentModelID != folder.persistentModelID {
                                            Text("in \(other.name)")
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
                } else if folder.folderType == .habits {
                    Section("Habits") {
                        if allHabits.isEmpty {
                            Text("No habits available").foregroundColor(.gray)
                        } else {
                            ForEach(allHabits) { habit in
                                let isSelected = selectedItems.contains(habit.id.uuidString)
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(habit.title)
                                        if let other = habit.folder, other.persistentModelID != folder.persistentModelID {
                                            Text("in \(other.name)")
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
            .navigationTitle("Edit Folder")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Edit Folder")
                        .font(.title2)
                        .fontWeight(.bold)
                }
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") { saveChanges() }
                        .disabled(folderName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func saveChanges() {
        folder.name = folderName
        folder.icon = selectedIcon
        folder.iconColor = selectedColorName

        if folder.folderType == .goals {
            for goal in allGoals {
                if selectedItems.contains(goal.id.uuidString) {
                    goal.folder = folder
                } else if goal.folder?.persistentModelID == folder.persistentModelID {
                    goal.folder = nil
                }
            }
        } else if folder.folderType == .habits {
            for habit in allHabits {
                if selectedItems.contains(habit.id.uuidString) {
                    habit.folder = folder
                } else if habit.folder?.persistentModelID == folder.persistentModelID {
                    habit.folder = nil
                }
            }
        }

        try? modelContext.save()
        dismiss()
    }
}
