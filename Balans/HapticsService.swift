#if canImport(UIKit)
import Foundation
import UIKit

protocol HapticsProviding {
    func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle)
    func notify(_ type: UINotificationFeedbackGenerator.FeedbackType)
}

struct HapticsService: HapticsProviding {
    func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let gen = UIImpactFeedbackGenerator(style: style)
        gen.impactOccurred()
    }
    func notify(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        let gen = UINotificationFeedbackGenerator()
        gen.notificationOccurred(type)
    }
}

extension HapticsService {
    func lightSuccess() { notify(.success) }
    func warning() { impact(.light) }
}
#endif
