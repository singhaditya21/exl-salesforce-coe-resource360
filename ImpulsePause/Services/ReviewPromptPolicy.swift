import Foundation

enum ReviewPromptPolicy {
    static let milestones: Set<Int> = [3, 10, 25, 50]
    static let minimumDaysBetweenPrompts: Double = 90.0

    enum StorageKey {
        static let lastPromptedMilestone = "impulsePause.review.lastPromptedMilestone"
        static let lastPromptDate = "impulsePause.review.lastPromptDate"
    }

    static func shouldRequestReview(
        totalSkippedCount: Int,
        now: Date = .now,
        defaults: UserDefaults = .standard
    ) -> Bool {
        guard milestones.contains(totalSkippedCount) else {
            return false
        }

        let lastMilestone = defaults.integer(forKey: StorageKey.lastPromptedMilestone)
        guard totalSkippedCount > lastMilestone else {
            return false
        }

        if let lastDate = defaults.object(forKey: StorageKey.lastPromptDate) as? Date {
            let daysSinceLast = now.timeIntervalSince(lastDate) / 86_400.0
            if daysSinceLast < minimumDaysBetweenPrompts {
                return false
            }
        }

        return true
    }

    static func recordPromptShown(
        milestone: Int,
        now: Date = .now,
        defaults: UserDefaults = .standard
    ) {
        defaults.set(milestone, forKey: StorageKey.lastPromptedMilestone)
        defaults.set(now, forKey: StorageKey.lastPromptDate)
    }
}
