import SwiftUI

struct HistoryView: View {
    @ObservedObject var vm: HistoryViewModel
    var results: [BalanceResult]
    var onSelect: (BalanceResult) -> Void

    var filtered: [BalanceResult] { vm.showTopOnly ? results.filter { $0.isBest } : results }

    var body: some View {
        Section {
            if filtered.isEmpty {
                ContentUnavailableView("No measurements yet", systemImage: "figure.stand", description: Text("Tap Start to record your first balance test."))
            } else {
                ForEach(filtered) { r in
                    HistoryRow(r: r, onTap: { onSelect(r) }, categoryColor: categoryColor(r.category))
                }
            }
        } header: {
            HStack {
                Text(vm.showTopOnly ? "History • Top" : "History")
                Spacer()
                Button { vm.showTopOnly.toggle() } label: {
                    Label(vm.showTopOnly ? "Show All" : "Show Top", systemImage: vm.showTopOnly ? "line.3.horizontal.decrease.circle" : "crown")
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private func categoryColor(_ category: String) -> Color {
        switch category {
        case "Good": return .green
        case "OK": return .orange
        default: return .red
        }
    }
}
