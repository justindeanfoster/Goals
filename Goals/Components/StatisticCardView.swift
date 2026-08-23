import SwiftUI

struct StatisticCardView: View {
    let value: String
    let label: String
    
    var body: some View {
        VStack(alignment: .center, spacing: 8) {
            Text(value)
                .font(.title2)
                .bold()
                .foregroundColor(.blue)
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity)
        .cellStyle()
        .overlay(
            RoundedRectangle(cornerRadius: Theme.cellCornerRadius)
                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
        )
    }
}
