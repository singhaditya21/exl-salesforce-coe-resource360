import Foundation
import UserNotifications

@MainActor
protocol NotificationScheduling {
    func scheduleUnlockNotification(for item: ImpulseItem, currencyCode: String, enabled: Bool) async
    func cancelNotification(for itemID: UUID)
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

    func cancelNotification(for itemID: UUID) {
        let identifier = Self.identifier(for: itemID)
        center.removePendingNotificationRequests(withIdentifiers: [identifier])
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
    private(set) var cancelledIDs: [UUID] = []
    private(set) var didCancelAll = false

    func scheduleUnlockNotification(for item: ImpulseItem, currencyCode: String, enabled: Bool) async {
        scheduledUnlockDates.removeValue(forKey: item.id)
        guard enabled, item.status == .cooling, item.targetUnlockAt > .now else { return }
        scheduledUnlockDates[item.id] = item.targetUnlockAt
    }

    func cancelNotification(for itemID: UUID) {
        scheduledUnlockDates.removeValue(forKey: itemID)
        cancelledIDs.append(itemID)
    }

    func cancelAllNotifications() {
        scheduledUnlockDates.removeAll()
        didCancelAll = true
    }
}
