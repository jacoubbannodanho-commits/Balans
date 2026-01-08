import Foundation

struct ShareService {
    func formattedText(for result: BalanceResult) -> String {
        let std = String(format: "%.2f°", result.stdDev)
        let date = result.date.formatted(date: .abbreviated, time: .shortened)
        return "Balance Score: \(result.score) (\(result.category))\nStdDev: \(std)\nDate: \(date)"
    }
}
