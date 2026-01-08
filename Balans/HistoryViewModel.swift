import Foundation
import Combine
import SwiftData

@MainActor
final class HistoryViewModel: ObservableObject {
    @Published var showTopOnly: Bool = false

    func deleteAll(_ results: [BalanceResult], in context: ModelContext) {
        results.forEach { context.delete($0) }
        try? context.save()
    }

    func delete(_ result: BalanceResult, in context: ModelContext) {
        context.delete(result)
        try? context.save()
    }
}

