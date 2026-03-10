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
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
        )
    }
}
