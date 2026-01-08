import Foundation
import Combine

struct WeeklyStats: Identifiable {
    let id: String // e.g., "2025-W01"
    let year: Int
    let weekOfYear: Int
    let averageScore: Double
    let maxScore: Int
    let count: Int
}

@MainActor
final class WeeklyStatsViewModel: ObservableObject {
    @Published private(set) var stats: [WeeklyStats] = []

    func compute(from results: [BalanceResult]) {
        guard !results.isEmpty else { stats = []; return }
        let calendar = Calendar(identifier: .iso8601)
        let grouped = Dictionary(grouping: results) { (r: BalanceResult) -> String in
            let comps = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: r.date)
            let year = comps.yearForWeekOfYear ?? 0
            let week = comps.weekOfYear ?? 0
            return String(format: "%04d-W%02d", year, week)
        }
        let aggregates: [WeeklyStats] = grouped.compactMap { key, values in
            // key is like "2025-W01"
            let parts = key.split(separator: "-")
            guard parts.count == 2 else { return nil }
            let yearStr = parts[0]
            let weekStr = parts[1].dropFirst() // drop 'W'
            guard let year = Int(yearStr), let week = Int(weekStr), week > 0 else { return nil }
            let scores = values.map { $0.score }
            let avg = scores.isEmpty ? 0 : Double(scores.reduce(0, +)) / Double(scores.count)
            let maxScore = scores.max() ?? 0
            return WeeklyStats(id: key, year: year, weekOfYear: week, averageScore: avg, maxScore: maxScore, count: scores.count)
        }
        stats = aggregates.sorted { lhs, rhs in
            if lhs.year == rhs.year { return lhs.weekOfYear > rhs.weekOfYear }
            return lhs.year > rhs.year
        }
    }
}
