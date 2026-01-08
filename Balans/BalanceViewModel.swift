import Foundation
import Combine
import UIKit
import SwiftData

@MainActor
final class BalanceViewModel: ObservableObject {
    @Published var isMeasuring: Bool = false
    @Published var elapsed: TimeInterval = 0
    @Published var currentTilt: Double = 0
    @Published var liveStdDev: Double = 0
    @Published var liveScore: Int = 100
    @Published var lastResult: BalanceResult?

    var onTargetReached: (() -> Void)?

    private let motion = MotionService()
    private var startDate: Date?
    private var samples: [Double] = []
    private var timer: Timer?

    // Measurement configuration
    var targetDuration: TimeInterval = 25 // seconds
    var sampleWindowForAnimation: Int = 50 // last N samples for live variability

    func start() {
        guard !isMeasuring else { return }
        isMeasuring = true
        elapsed = 0
        samples.removeAll(keepingCapacity: true)
        startDate = Date()

        // Start wall timer for elapsed
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            guard let self = self, let start = self.startDate else { return }
            self.elapsed = Date().timeIntervalSince(start)
            if self.elapsed >= self.targetDuration {
                self.timer?.invalidate()
                self.timer = nil
                self.motion.stop()
                self.isMeasuring = false
                self.onTargetReached?()
            }
        }

        motion.start { [weak self] tilt in
            guard let self = self else { return }
            Task { @MainActor in
                self.currentTilt = tilt
                self.samples.append(tilt)
                self.updateLiveStats()
            }
        }
    }

    func stop() async {
        guard isMeasuring else { return }
        isMeasuring = false
        motion.stop()
        timer?.invalidate()
        timer = nil

        // Final stats
        let std = Self.standardDeviation(of: samples)
        let score = BalanceScoring.score(stdDevDegrees: std)
        liveStdDev = std
        liveScore = score
    }

    func stopAndSave(using context: ModelContext, existingResults: [BalanceResult]) async {
        await stop()
        guard let result = finalizeResult() else { return }
        // Determine top by highest score
        if let top = existingResults.max(by: { $0.score < $1.score }) {
            if result.score > top.score {
                top.isBest = false
                result.isBest = true
                let gen = UINotificationFeedbackGenerator()
                gen.notificationOccurred(.success)
            }
        } else {
            result.isBest = true
        }
        context.insert(result)
        try? context.save()
        lastResult = result
    }

    private func updateLiveStats() {
        let window = samples.suffix(sampleWindowForAnimation)
        let std = Self.standardDeviation(of: Array(window))
        liveStdDev = std
        liveScore = BalanceScoring.score(stdDevDegrees: std)
    }

    static func standardDeviation(of values: [Double]) -> Double {
        guard values.count > 1 else { return 0 }
        let mean = values.reduce(0, +) / Double(values.count)
        let variance = values.reduce(0) { $0 + pow($1 - mean, 2) } / Double(values.count - 1)
        return sqrt(variance)
    }

    func finalizeResult() -> BalanceResult? {
        guard let start = startDate else { return nil }
        let duration = elapsed
        let std = liveStdDev
        let score = liveScore
        let category = BalanceCategory.category(for: score)
        return BalanceResult(date: start, durationSeconds: duration, stdDev: std, score: score, category: category)
    }
}
