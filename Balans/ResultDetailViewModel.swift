import Foundation
import Combine
import SwiftData

@MainActor
final class ResultDetailViewModel: ObservableObject {
    let shareService = ShareService()

    func shareText(for result: BalanceResult) -> String {
        shareService.formattedText(for: result)
    }

    func delete(_ result: BalanceResult, in context: ModelContext) {
        context.delete(result)
        try? context.save()
    }
}

