import UIKit

@MainActor
enum HapticEngine {
    private static let light = UIImpactFeedbackGenerator(style: .light)
    private static let medium = UIImpactFeedbackGenerator(style: .medium)
    private static let rigid = UIImpactFeedbackGenerator(style: .rigid)
    private static let notifier = UINotificationFeedbackGenerator()

    static func stepTick(enabled: Bool) {
        guard enabled else { return }
        light.impactOccurred()
    }

    static func bandSnap(enabled: Bool) {
        guard enabled else { return }
        medium.impactOccurred()
    }

    static func stampPress(enabled: Bool) {
        guard enabled else { return }
        rigid.impactOccurred()
    }

    static func savedSuccess(enabled: Bool) {
        guard enabled else { return }
        notifier.notificationOccurred(.success)
    }
}
