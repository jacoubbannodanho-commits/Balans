import SwiftUI

struct HistoryRow: View {
    let r: BalanceResult
    let onTap: () -> Void
    let categoryColor: Color
    var onDelete: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(r.date, format: Date.FormatStyle(date: .abbreviated, time: .shortened))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(r.category)
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(categoryColor.opacity(0.18))
                        .foregroundStyle(categoryColor)
                        .clipShape(Capsule())
                }
                HStack(alignment: .firstTextBaseline) {
                    Text("Score: \(r.score)")
                        .font(.headline)
                        .monospacedDigit()
                    Spacer()
                    Text(String(format: "StdDev: %.2f°", r.stdDev))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            if let onDelete {
                Button(role: .destructive) {
                    onDelete()
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(.bordered)
            }
        }
        .padding(12)
        .background(.thinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.06), radius: 6, x: 0, y: 3)
        .contentShape(Rectangle())
        .onTapGesture { onTap() }
        .overlay(alignment: .topTrailing) {
            if r.isBest {
                HStack(spacing: 4) { Image(systemName: "crown.fill"); Image(systemName: "star.fill") }
                    .font(.caption)
                    .foregroundStyle(.yellow)
                    .padding(6)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                    .shadow(radius: 4)
                    .padding(6)
            }
        }
    }
}
