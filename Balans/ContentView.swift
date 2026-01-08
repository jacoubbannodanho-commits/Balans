//
//  ContentView.swift
//  Balans
//
//  Created by Jacoub Banno Danho on 2025-12-23.
//

import SwiftUI
import SwiftData
import UIKit

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \BalanceResult.date, order: .reverse) private var results: [BalanceResult]

    @StateObject private var vm = BalanceViewModel()
    @StateObject private var historyVM = HistoryViewModel()

    @State private var showTips: Bool = true
    @State private var selectedResult: BalanceResult?
    @State private var showDeleteAllConfirm: Bool = false
    @State private var shareItem: BalanceResult?
    @State private var showWeeklyStats: Bool = false

    private var filteredResults: [BalanceResult] {
        historyVM.showTopOnly ? results.filter { $0.isBest } : results
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 12) {
                    // Tips Section
                    if showTips && !vm.isMeasuring && results.isEmpty {
                        TipsCard(dismiss: { withAnimation { showTips = false } })
                            .padding(.horizontal, 16)
                    }

                    // Hero Section
                    HeroCard(amplitude: animationAmplitude)
                        .padding(.horizontal, 16)

                    // Top Score chip
                    if let top = results.max(by: { $0.score < $1.score }) {
                        TopScoreChip(score: top.score)
                            .padding(.horizontal, 16)
                    }

                    Button {
                        showWeeklyStats = true
                    } label: {
                        Label("Veckostatistik", systemImage: "calendar")
                    }
                    .buttonStyle(.borderedProminent)
                    .padding(.horizontal, 16)

                    // Live Section (via LiveMeasureView)
                    LiveMeasureView(vm: vm, startAction: {
                        let haptics = HapticsService()
                        haptics.impact(.medium)
                        vm.start()
                    }, stopAndSave: {
                        Task { await vm.stopAndSave(using: modelContext, existingResults: results) }
                    })
                    .padding(.horizontal, 16)

                    // Result summary (if any)
                    if let lr = vm.lastResult {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack { Text("Score"); Spacer(); Text("\(lr.score)").bold() }
                            HStack { Text("Category"); Spacer(); Text(lr.category) }
                            HStack { Text("StdDev"); Spacer(); Text(String(format: "%.2f°", lr.stdDev)) }
                            HStack { Text("Date"); Spacer(); Text(lr.date.formatted(date: .abbreviated, time: .shortened)) }
                            HStack {
                                Button("Share") { shareItem = lr }.buttonStyle(.borderedProminent)
                                Button("Retest") { vm.start() }.buttonStyle(.bordered)
                            }
                        }
                        .padding(16)
                        .background(.ultraThinMaterial)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding(.horizontal, 16)
                    }

                    // History
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text(historyVM.showTopOnly ? "History • Top" : "History")
                            Spacer()
                            Button { historyVM.showTopOnly.toggle() } label: {
                                Label(historyVM.showTopOnly ? "Show All" : "Show Top", systemImage: historyVM.showTopOnly ? "line.3.horizontal.decrease.circle" : "crown")
                            }
                            .buttonStyle(.bordered)
                        }
                        let filtered = historyVM.showTopOnly ? results.filter { $0.isBest } : results
                        ForEach(filtered) { r in
                            HistoryRow(r: r, onTap: { selectedResult = r }, categoryColor: categoryColor(r.category), onDelete: {
                                historyVM.delete(r, in: modelContext)
                                HapticsService().warning()
                            })
                        }
                        let count = results.count
                        let top = results.max(by: { $0.score < $1.score })?.score ?? 0
                        Text("Total: \(count) • Top: \(top)")
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 24)
                }
            }
            .background(
                ZStack {
                    // Soft multi-stop gradient background
                    LinearGradient(
                        colors: [
                            Color(red: 0.11, green: 0.12, blue: 0.17),              // deep indigo
                            Color(red: 0.16, green: 0.18, blue: 0.25),              // night blue
                            Color.accentColor.opacity(0.25),                        // accent haze
                            Color(red: 0.95, green: 0.75, blue: 0.90).opacity(0.15) // pink glow
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .ignoresSafeArea()

                    // Subtle radial highlight
                    RadialGradient(
                        colors: [Color.white.opacity(0.22), Color.clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: 600
                    )
                    .blendMode(.softLight)
                    .ignoresSafeArea()
                }
                .allowsHitTesting(false)
            )
            .navigationTitle("Balans")
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button { historyVM.showTopOnly.toggle() } label: {
                        Label(historyVM.showTopOnly ? "Show All" : "Show Top", systemImage: historyVM.showTopOnly ? "line.3.horizontal.decrease.circle" : "crown")
                    }
                    Button(role: .destructive) { showDeleteAllConfirm = true } label: {
                        Label("Delete All", systemImage: "trash")
                    }
                }
            }
            .alert("Delete all measurements?", isPresented: $showDeleteAllConfirm) {
                Button("Delete All", role: .destructive) {
                    for r in results { modelContext.delete(r) }
                    try? modelContext.save()
                }
                Button("Cancel", role: .cancel) {}
            } message: { Text("This will remove your entire history.") }
            .sheet(item: $selectedResult) { r in
                ResultDetailSheet(result: r, onShare: { shareItem = r }, onDelete: {
                    modelContext.delete(r)
                    try? modelContext.save()
                })
            }
            .sheet(item: $shareItem) { r in
                ShareSheet(items: ["Balance Score: \(r.score) (\(r.category))\nStdDev: \(String(format: "%.2f°", r.stdDev))\nDate: \(r.date.formatted())"])
            }
            .sheet(isPresented: $showWeeklyStats) {
                WeeklyStatsView(results: results)
            }
        }
    }

    private var historyHeader: some View {
        HStack {
            Text(historyVM.showTopOnly ? "History • Top" : "History")
            Spacer()
            Button { historyVM.showTopOnly.toggle() } label: {
                Label(historyVM.showTopOnly ? "Show All" : "Show Top", systemImage: historyVM.showTopOnly ? "line.3.horizontal.decrease.circle" : "crown")
            }
            .buttonStyle(.bordered)
        }
    }

    private var animationAmplitude: CGFloat {
        // Map std dev (degrees) to 0..30 pts with easing for small values
        let std = vm.liveStdDev
        let clamped = max(0, min(6, std))
        let eased = pow(clamped / 6.0, 0.7) // more responsive at low sway
        let amp = eased * 30
        return vm.isMeasuring ? CGFloat(amp) : 0
    }

    private func categoryColor(_ category: String) -> Color {
        switch category {
        case "Good": return .green
        case "OK": return .orange
        default: return .red
        }
    }

    private func timeString(_ t: TimeInterval) -> String {
        let s = Int(t.rounded())
        let mm = s / 60
        let ss = s % 60
        return String(format: "%02d:%02d", mm, ss)
    }
}

// Moved to HistoryRow.swift
// private struct HistoryRow: View {
//     let r: BalanceResult
//     let onTap: () -> Void
//     let categoryColor: Color
//     var body: some View {
//         VStack(alignment: .leading, spacing: 8) {
//             HStack {
//                 Text(r.date, format: Date.FormatStyle(date: .abbreviated, time: .shortened)).font(.subheadline)
//                 Spacer()
//                 Text(r.category)
//                     .font(.caption)
//                     .padding(.horizontal, 8)
//                     .padding(.vertical, 4)
//                     .background(categoryColor.opacity(0.15))
//                     .foregroundStyle(categoryColor)
//                     .clipShape(Capsule())
//             }
//             HStack(alignment: .firstTextBaseline) {
//                 Text("Score: \(r.score)").font(.headline)
//                 Spacer()
//                 Text(String(format: "StdDev: %.2f°", r.stdDev)).font(.footnote).foregroundStyle(.secondary)
//             }
//         }
//         .contentShape(Rectangle())
//         .onTapGesture { onTap() }
//         .overlay(alignment: .topTrailing) {
//             if r.isBest {
//                 HStack(spacing: 4) { Image(systemName: "crown.fill"); Image(systemName: "star.fill") }
//                     .font(.caption)
//                     .foregroundStyle(.yellow)
//                     .padding(6)
//                     .background(.ultraThinMaterial)
//                     .clipShape(Capsule())
//                     .shadow(radius: 4)
//             }
//         }
//     }
// }

private struct HeroCard: View {
    let amplitude: CGFloat
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20)
                .fill(.ultraThinMaterial)
                .shadow(color: Color.white.opacity(0.06), radius: 10, x: 0, y: 1)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .strokeBorder(
                            LinearGradient(colors: [Color.white.opacity(0.35), Color.accentColor.opacity(0.2)], startPoint: .topLeading, endPoint: .bottomTrailing),
                            lineWidth: 1
                        )
                )
                .frame(height: 240)
            TimelineView(.animation) { context in
                let t = context.date.timeIntervalSinceReferenceDate
                let phase = CGFloat(sin(t * 2 * .pi * 0.6))
                Image("mascot")
                    .resizable()
                    .scaledToFit()
                    .frame(height: 220)
                    .offset(x: phase * amplitude)
                    .scaleEffect(1.02 + 0.01 * phase)
                    .shadow(color: .black.opacity(0.12), radius: 18, x: 0, y: 10)
                    .shadow(color: Color.accentColor.opacity(0.25), radius: 24, x: 0, y: 8)
            }
        }
    }
}

private struct TopScoreChip: View {
    let score: Int
    var body: some View {
        HStack {
            Label("Top Score: \(score)", systemImage: "crown.fill")
                .tint(.accentColor)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    LinearGradient(colors: [Color.white.opacity(0.25), Color.white.opacity(0.10)], startPoint: .top, endPoint: .bottom)
                )
                .clipShape(Capsule())
            Spacer()
        }
    }
}

private struct LiveSection: View {
    let isMeasuring: Bool
    let elapsed: TimeInterval
    let stdDev: Double
    let score: Int
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(isMeasuring ? "Measuring…" : "Ready").font(.headline)
                    Text("We save all measurements and highlight your top score.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Spacer()
                Text(timeString(elapsed))
                    .monospacedDigit().font(.system(size: 28, weight: .bold))
            }
            HStack(spacing: 16) {
                VStack { Text("Live StdDev").font(.caption).foregroundStyle(.secondary); Text(String(format: "%.2f°", stdDev)).font(.headline) }
                VStack { Text("Live Score").font(.caption).foregroundStyle(.secondary); Text("\(score)").font(.headline) }
            }
        }
    }
    private func timeString(_ t: TimeInterval) -> String {
        let s = Int(t.rounded()); let mm = s / 60; let ss = s % 60
        return String(format: "%02d:%02d", mm, ss)
    }
}

private struct SilhouetteView: View {
    let amplitude: CGFloat

    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let phase = CGFloat(sin(t * 2 * .pi * 0.6))
            GeometryReader { geo in
                let shape = SilhouetteShape()
                shape
                    .fill(LinearGradient(colors: [Color.accentColor.opacity(0.95), Color.accentColor.opacity(0.65)], startPoint: .top, endPoint: .bottom))
                    .overlay(
                        shape.stroke(.white.opacity(0.35), lineWidth: 1)
                            .blur(radius: 0.5)
                            .blendMode(.overlay)
                    )
                    .shadow(color: .black.opacity(0.12), radius: 18, x: 0, y: 10)
                    .shadow(color: Color.accentColor.opacity(0.25), radius: 24, x: 0, y: 8)
                    .offset(x: phase * amplitude)
                    .scaleEffect(1.02 + 0.01 * phase)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            }
            .clipped()
        }
    }
}

// A more human-like silhouette with rounded joints and refined limbs
private struct SilhouetteShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let h = rect.height
        let cx = w * 0.5

        // Proportions
        let headR = w * 0.09
        let neckY = h * 0.18
        let shoulderY = h * 0.28
        let hipY = h * 0.62
        let shoulderW = w * 0.28
        let hipW = w * 0.18

        // Head
        p.addEllipse(in: CGRect(x: cx - headR, y: headR * 0.2, width: headR * 2, height: headR * 2))

        // Torso (rounded diamond-like)
        let chest = CGRect(x: cx - shoulderW/2, y: shoulderY - (shoulderW*0.25), width: shoulderW, height: (hipY - shoulderY))
        p.addRoundedRect(in: chest, cornerSize: CGSize(width: 16, height: 16))

        // Shoulders line (soft curve)
        p.move(to: CGPoint(x: cx - shoulderW/2, y: shoulderY))
        p.addQuadCurve(to: CGPoint(x: cx + shoulderW/2, y: shoulderY), control: CGPoint(x: cx, y: shoulderY - 10))

        // Arms (curved, slightly downward)
        p.move(to: CGPoint(x: cx - shoulderW/2, y: shoulderY + 4))
        p.addQuadCurve(to: CGPoint(x: cx - shoulderW/2 - w*0.12, y: shoulderY + h*0.18), control: CGPoint(x: cx - shoulderW/2 - w*0.06, y: shoulderY + h*0.08))
        p.move(to: CGPoint(x: cx + shoulderW/2, y: shoulderY + 4))
        p.addQuadCurve(to: CGPoint(x: cx + shoulderW/2 + w*0.12, y: shoulderY + h*0.18), control: CGPoint(x: cx + shoulderW/2 + w*0.06, y: shoulderY + h*0.08))

        // Hips line
        p.move(to: CGPoint(x: cx - hipW/2, y: hipY))
        p.addQuadCurve(to: CGPoint(x: cx + hipW/2, y: hipY), control: CGPoint(x: cx, y: hipY + 8))

        // Legs
        p.move(to: CGPoint(x: cx - hipW/2, y: hipY))
        p.addQuadCurve(to: CGPoint(x: cx - hipW/2 - w*0.10, y: h * 0.95), control: CGPoint(x: cx - hipW/2 - w*0.06, y: h * 0.78))
        p.move(to: CGPoint(x: cx + hipW/2, y: hipY))
        p.addQuadCurve(to: CGPoint(x: cx + hipW/2 + w*0.10, y: h * 0.95), control: CGPoint(x: cx + hipW/2 + w*0.06, y: h * 0.78))

        return p
    }
}

private struct TipsCard: View {
    var dismiss: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "figure.stand")
                Text("How to measure best")
                    .font(.headline)
                Spacer()
                Button(action: dismiss) { Image(systemName: "xmark.circle.fill") }
                    .buttonStyle(.plain)
            }
            Text("Stand still for ~25s, hold phone against chest or keep in pocket. Relax shoulders, look forward.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(
            LinearGradient(colors: [Color.white.opacity(0.18), Color.white.opacity(0.08)], startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(radius: 6)
    }
}

private struct ResultDetailSheet: View {
    let result: BalanceResult
    var onShare: () -> Void
    var onDelete: () -> Void
    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                HStack {
                    Text("Score")
                    Spacer()
                    Text("\(result.score)").bold()
                }
                HStack {
                    Text("Category")
                    Spacer()
                    Text(result.category)
                }
                HStack {
                    Text("StdDev")
                    Spacer()
                    Text(String(format: "%.2f°", result.stdDev))
                }
                HStack {
                    Text("Date")
                    Spacer()
                    Text(result.date.formatted(date: .abbreviated, time: .shortened))
                }
                Spacer()
                HStack {
                    Button("Share") { onShare() }
                        .buttonStyle(.borderedProminent)
                    Button("Delete", role: .destructive) { onDelete() }
                        .buttonStyle(.bordered)
                }
            }
            .padding()
            .background(
                LinearGradient(colors: [Color.white.opacity(0.18), Color.white.opacity(0.08)], startPoint: .topLeading, endPoint: .bottomTrailing)
            )
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .navigationTitle("Measurement")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

private struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

#Preview {
    ContentView()
        .modelContainer(for: BalanceResult.self, inMemory: true)
}

