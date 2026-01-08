import SwiftUI

struct LiveMeasureView: View {
    @ObservedObject var vm: BalanceViewModel
    var startAction: () -> Void
    var stopAndSave: () -> Void

    private var animationAmplitude: CGFloat {
        let std = vm.liveStdDev
        let clamped = max(0, min(6, std))
        let eased = pow(clamped / 6.0, 0.7)
        let amp = eased * 30
        return vm.isMeasuring ? CGFloat(amp) : 0
    }

    var body: some View {
        Section("Live") {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(vm.isMeasuring ? "Measuring…" : "Ready").font(.headline)
                        Text("We save all measurements and highlight your top score.")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(timeString(vm.elapsed))
                        .monospacedDigit().font(.system(size: 28, weight: .bold))
                }
                HStack(spacing: 16) {
                    VStack {
                        Text("Live StdDev").font(.caption).foregroundStyle(.secondary)
                        Text(String(format: "%.2f°", vm.liveStdDev)).font(.headline)
                    }
                    VStack {
                        Text("Live Score").font(.caption).foregroundStyle(.secondary)
                        Text("\(vm.liveScore)").font(.headline)
                    }
                }
                HStack {
                    Button(vm.isMeasuring ? "Stop" : "Start") {
                        if vm.isMeasuring { stopAndSave() } else { startAction() }
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
    }

    private func timeString(_ t: TimeInterval) -> String {
        let s = Int(t.rounded())
        let mm = s / 60
        let ss = s % 60
        return String(format: "%02d:%02d", mm, ss)
    }
}
