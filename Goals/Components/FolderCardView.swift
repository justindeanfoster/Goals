import SwiftUI

struct FolderCardView: View {
    let folderName: String
    let icon: String
    let iconColor: Color
    let itemCount: Int
    let itemLabel: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(iconColor)
                Text(folderName)
                    .font(.headline)
                    .foregroundColor(.primary)
                    .lineLimit(2)
            }
            Text("\(itemCount) \(itemLabel)\(itemCount == 1 ? "" : "s")")
                .font(.caption)
                .foregroundColor(.gray)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemGray6))
        .cornerRadius(10)
        .shadow(radius: 2, x: 0, y: 2)
    }
}

#Preview {
    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
        FolderCardView(folderName: "Morning Routine", icon: "folder.fill", iconColor: .orange, itemCount: 5, itemLabel: "habit")
        FolderCardView(folderName: "Completed Goals", icon: "folder.fill", iconColor: .green, itemCount: 3, itemLabel: "goal")
    }
    .padding()
}
