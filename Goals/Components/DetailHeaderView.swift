import SwiftUI

/// Large title header shown at the top of ``GoalDetailView`` and
/// ``HabitDetailView``. Previously duplicated inline in both files.
struct DetailHeaderView: View {
    let title: String

    var body: some View {
        HStack {
            Text(title)
                .font(.largeTitle)
                .bold()
            Spacer()
        }
        .padding()
    }
}

/// The trailing "..." toolbar menu shown on ``GoalDetailView`` and
/// ``HabitDetailView``. Previously duplicated inline in both files.
struct DetailMenuButton: View {
    let onEdit: () -> Void

    var body: some View {
        Menu {
            Button(action: onEdit) {
                Label("Edit", systemImage: "pencil")
            }
        } label: {
            Image(systemName: "ellipsis.circle.fill")
                .font(.title2)
                .foregroundColor(.blue)
        }
    }
}
