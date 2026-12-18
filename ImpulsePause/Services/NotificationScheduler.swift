import Foundation
import UserNotifications

@MainActor
protocol NotificationScheduling {
    func scheduleUnlockNotification(for item: ImpulseItem, currencyCode: String, enabled: Bool) async
    func schedulePostPurchaseReflection(for item: ImpulseItem, enabled: Bool) async
    func cancelNotification(for itemID: UUID)
    func cancelReflectionNotification(for itemID: UUID)
    func cancelAllNotifications()
}

@MainActor
final class LocalNotificationScheduler: NotificationScheduling {
    static let shared = LocalNotificationScheduler()
    private let center: UNUserNotificationCenter

    init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    static func identifier(for itemID: UUID) -> String {
        "impulse-pause-\(itemID.uuidString)"
    }

    static func reflectionIdentifier(for itemID: UUID) -> String {
        "impulse-reflect-\(itemID.uuidString)"
    }

    func scheduleUnlockNotification(for item: ImpulseItem, currencyCode: String, enabled: Bool) async {
        let identifier = Self.identifier(for: item.id)
        center.removePendingNotificationRequests(withIdentifiers: [identifier])

        guard enabled,
              item.status == .cooling,
              item.targetUnlockAt > .now else {
            return
        }

        let granted = await requestAuthorizationIfNeeded()
        guard granted else { return }

        let content = UNMutableNotificationContent()
        content.title = "Cooling-Off Complete"
        let formattedPrice = PauseFormatters.currency(item.price, currencyCode: currencyCode)
        content.body = "Your pause for \(item.title) (\(formattedPrice)) is done. Still worth buying, or bank the savings?"
        content.sound = .default

        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: item.targetUnlockAt
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)

        try? await center.add(request)
    }

    /// Schedules a 30-day post-purchase "Worth It or Regret It?" follow-up reminder
    func schedulePostPurchaseReflection(for item: ImpulseItem, enabled: Bool) async {
        let identifier = Self.reflectionIdentifier(for: item.id)
        center.removePendingNotificationRequests(withIdentifiers: [identifier])

        guard enabled,
              item.status.isPurchased,
              item.purchaseReflection == nil else {
            return
        }

        let granted = await requestAuthorizationIfNeeded()
        guard granted else { return }

        let baseDate = item.resolvedAt ?? .now
        let checkInDate = baseDate.addingTimeInterval(30 * 24 * 3600)
        guard checkInDate > .now else { return }

        let content = UNMutableNotificationContent()
        content.title = "30-Day Purchase Check-In"
        content.body = "Still glad you bought \(item.title)? Open Impulse Pause to mark it Worth It or Regretted."
        content.sound = .default

        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: checkInDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        try? await center.add(request)
    }

    func cancelNotification(for itemID: UUID) {
        center.removePendingNotificationRequests(withIdentifiers: [Self.identifier(for: itemID)])
    }

    func cancelReflectionNotification(for itemID: UUID) {
        center.removePendingNotificationRequests(withIdentifiers: [Self.reflectionIdentifier(for: itemID)])
    }

    func cancelAllNotifications() {
        center.removeAllPendingNotificationRequests()
    }

    private func requestAuthorizationIfNeeded() async -> Bool {
        let settings = await center.notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        case .denied:
            return false
        @unknown default:
            return false
        }
    }
}

@MainActor
final class MockNotificationScheduler: NotificationScheduling {
    private(set) var scheduledUnlockDates: [UUID: Date] = [:]
    private(set) var scheduledReflectionDates: [UUID: Date] = [:]
    private(set) var cancelledIDs: [UUID] = []
    private(set) var cancelledReflectionIDs: [UUID] = []
    private(set) var didCancelAll = false

    func scheduleUnlockNotification(for item: ImpulseItem, currencyCode: String, enabled: Bool) async {
        scheduledUnlockDates.removeValue(forKey: item.id)
        guard enabled, item.status == .cooling, item.targetUnlockAt > .now else { return }
        scheduledUnlockDates[item.id] = item.targetUnlockAt
    }

    func schedulePostPurchaseReflection(for item: ImpulseItem, enabled: Bool) async {
        scheduledReflectionDates.removeValue(forKey: item.id)
        guard enabled, item.status.isPurchased, item.purchaseReflection == nil else { return }
        let baseDate = item.resolvedAt ?? .now
        scheduledReflectionDates[item.id] = baseDate.addingTimeInterval(30 * 24 * 3600)
    }

    func cancelNotification(for itemID: UUID) {
        scheduledUnlockDates.removeValue(forKey: itemID)
        cancelledIDs.append(itemID)
    }

    func cancelReflectionNotification(for itemID: UUID) {
        scheduledReflectionDates.removeValue(forKey: itemID)
        cancelledReflectionIDs.append(itemID)
    }

    func cancelAllNotifications() {
        scheduledUnlockDates.removeAll()
        scheduledReflectionDates.removeAll()
        didCancelAll = true
    }
}
