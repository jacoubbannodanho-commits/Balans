import Foundation
import SwiftData

@Model
final class BalanceResult {
    var id: UUID
    var date: Date
    var durationSeconds: Double
    var stdDev: Double
    var score: Int
    var category: String
    var isBest: Bool

    init(date: Date = Date(), durationSeconds: Double, stdDev: Double, score: Int, category: String, isBest: Bool = false) {
        self.id = UUID()
        self.date = date
        self.durationSeconds = durationSeconds
        self.stdDev = stdDev
        self.score = score
        self.category = category
        self.isBest = isBest
    }
}

struct BalanceCategory {
    static func category(for score: Int) -> String {
        switch score {
        case ..<40: return "Poor"
        case 40..<70: return "OK"
        default: return "Good"
        }
    }
}

struct BalanceScoring {
    // Choose k so that ~1 degree => ~90 score, ~5 degrees => ~45 score
    static let k: Double = 11.0

    static func score(stdDevDegrees: Double) -> Int {
        let raw = 100.0 - k * stdDevDegrees
        let clamped = max(0.0, min(100.0, raw))
        return Int(round(clamped))
    }
}
