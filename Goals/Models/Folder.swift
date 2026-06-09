import Foundation
import SwiftData

enum FolderType: String, Codable {
    case goals
    case habits
    case custom
}

@Model
final class Folder {
    var name: String = ""
    var icon: String = "folder.fill"
    var iconColor: String = "orange"
    var folderTypeRaw: String = FolderType.goals.rawValue

    @Relationship(deleteRule: .nullify, inverse: \Goal.folder)
    var goals: [Goal] = []

    @Relationship(deleteRule: .nullify, inverse: \Habit.folder)
    var habits: [Habit] = []

    var folderType: FolderType {
        get { FolderType(rawValue: folderTypeRaw) ?? .goals }
        set { folderTypeRaw = newValue.rawValue }
    }

    init(name: String, icon: String = "folder.fill", iconColor: String = "orange", folderType: FolderType) {
        self.name = name
        self.icon = icon
        self.iconColor = iconColor
        self.folderTypeRaw = folderType.rawValue
    }
}
