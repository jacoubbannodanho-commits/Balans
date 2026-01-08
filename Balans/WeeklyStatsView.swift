import SwiftUI

struct WeeklyStatsView: View {
    @StateObject private var vm = WeeklyStatsViewModel()
    let results: [BalanceResult]

    private var latestSummary: (week: Int, year: Int, avg: Double, best: Int)? {
        guard let first = vm.stats.first else { return nil }
        return (first.weekOfYear, first.year, first.averageScore, first.maxScore)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    if let s = latestSummary {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Senaste vecka")
                                .font(.headline)
                            HStack {
                                Label(String(format: "Medel: %.1f", s.avg), systemImage: "chart.line.uptrend.xyaxis")
                                Spacer()
                                Label("Bäst: \(s.best)", systemImage: "crown.fill")
                            }
                        }
                        .padding(14)
                        .background(.thinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .shadow(color: .black.opacity(0.08), radius: 6, x: 0, y: 4)
                        .padding(.horizontal, 16)
                    }

                    ForEach(vm.stats) { s in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Text("Vecka \(s.weekOfYear), \(s.year)")
                                    .font(.headline)
                                Spacer()
                                Text("\(s.count) mätningar")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            HStack {
                                Label(String(format: "Medel: %.1f", s.averageScore), systemImage: "chart.bar.xaxis")
                                Spacer()
                                Label("Bäst: \(s.maxScore)", systemImage: "crown")
                            }
                        }
                        .padding(12)
                        .background(color(for: s.averageScore))
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .shadow(color: .black.opacity(0.08), radius: 6, x: 0, y: 4)
                        .padding(.horizontal, 16)
                    }

                    if vm.stats.isEmpty {
                        ContentUnavailableView("Ingen data ännu", systemImage: "calendar")
                            .padding(.top, 40)
                    }
                }
            }
            .navigationTitle("Veckostatistik")
            .onAppear { vm.compute(from: results) }
        }
    }

    private func color(for avg: Double) -> some ShapeStyle {
        switch avg {
        case ..<40: return Color.red.opacity(0.15)
        case 40..<70: return Color.orange.opacity(0.15)
        default: return Color.green.opacity(0.15)
        }
    }
}

#Preview {
    WeeklyStatsView(results: [])
}
