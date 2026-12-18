import Foundation
import SwiftData
import WidgetKit

struct PendingSharedImpulse: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let title: String
    let priceCents: Int64
    let categoryRaw: String
    let triggerRaw: String
    let durationHours: Int
    let notes: String
    let sourceURLString: String?
    let createdAt: Date
}

enum PendingWidgetAction: Codable, Equatable, Sendable {
    case skipItem(id: UUID, actedAt: Date)
    case snoozeItem(id: UUID, hours: Int, actedAt: Date)
}

struct SharedAppGroupQueue: Codable, Equatable, Sendable {
    var pendingImpulses: [PendingSharedImpulse]
    var pendingWidgetActions: [PendingWidgetAction]

    static let empty = SharedAppGroupQueue(pendingImpulses: [], pendingWidgetActions: [])
}

enum SharedInboxStore {
    static let appGroupIdentifier = "group.com.adityasingh.ImpulsePause"
    static let queueFileName = "shared-action-inbox.json"

    static func queueFileURL(overrideDirectory: URL? = nil) -> URL? {
        if let overrideDirectory {
            return overrideDirectory.appendingPathComponent(queueFileName)
        }
        if let groupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier) {
            return groupURL.appendingPathComponent(queueFileName)
        }
        return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent(queueFileName)
    }

    static func loadQueue(overrideDirectory: URL? = nil) -> SharedAppGroupQueue {
        guard let url = queueFileURL(overrideDirectory: overrideDirectory),
              let data = try? Data(contentsOf: url) else {
            return .empty
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode(SharedAppGroupQueue.self, from: data)) ?? .empty
    }

    static func saveQueue(_ queue: SharedAppGroupQueue, overrideDirectory: URL? = nil) {
        guard let url = queueFileURL(overrideDirectory: overrideDirectory) else { return }
        try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(queue) {
            try? data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        }
    }

    static func enqueueSharedImpulse(_ impulse: PendingSharedImpulse, overrideDirectory: URL? = nil) {
        var queue = loadQueue(overrideDirectory: overrideDirectory)
        queue.pendingImpulses.append(impulse)
        saveQueue(queue, overrideDirectory: overrideDirectory)
    }

    static func enqueueWidgetAction(_ action: PendingWidgetAction, overrideDirectory: URL? = nil) {
        var queue = loadQueue(overrideDirectory: overrideDirectory)
        queue.pendingWidgetActions.append(action)
        saveQueue(queue, overrideDirectory: overrideDirectory)
    }

    /// Reconciles queued Share Extension items & interactive Widget actions into SwiftData
    @MainActor
    @discardableResult
    static func drainIntoSwiftData(
        context: ModelContext,
        preferences: PausePreferences,
        scheduler: NotificationScheduling? = nil,
        overrideDirectory: URL? = nil,
        reloadWidgets: Bool = true
    ) async -> Int {
        let activeScheduler = scheduler ?? LocalNotificationScheduler.shared
        let queue = loadQueue(overrideDirectory: overrideDirectory)
        guard !queue.pendingImpulses.isEmpty || !queue.pendingWidgetActions.isEmpty else {
            return 0
        }

        // Clear queue immediately to prevent duplicate ingestion
        saveQueue(.empty, overrideDirectory: overrideDirectory)

        let existing = (try? context.fetch(FetchDescriptor<ImpulseItem>())) ?? []
        var byID: [UUID: ImpulseItem] = Dictionary(uniqueKeysWithValues: existing.map { ($0.id, $0) })
        var processedCount = 0

        for pending in queue.pendingImpulses where byID[pending.id] == nil {
            let item = ImpulseItem(
                id: pending.id,
                title: pending.title,
                price: Decimal(pending.priceCents) / Decimal(100),
                category: ItemCategory(rawValue: pending.categoryRaw) ?? .other,
                trigger: ImpulseTrigger(rawValue: pending.triggerRaw) ?? .socialMedia,
                createdAt: pending.createdAt,
                durationHours: pending.durationHours,
                notes: pending.notes,
                sourceURLString: pending.sourceURLString
            )
            context.insert(item)
            byID[item.id] = item
            processedCount += 1

            await activeScheduler.scheduleUnlockNotification(
                for: item,
                currencyCode: preferences.currencyCode,
                enabled: preferences.notificationsEnabled
            )
        }

        for action in queue.pendingWidgetActions {
            switch action {
            case let .skipItem(id, actedAt):
                if let item = byID[id], !item.status.isResolved {
                    item.markSkipped(at: actedAt)
                    activeScheduler.cancelNotification(for: id)
                    processedCount += 1
                }
            case let .snoozeItem(id, hours, actedAt):
                if let item = byID[id], !item.status.isResolved {
                    item.snooze(hours: hours, at: actedAt)
                    await activeScheduler.scheduleUnlockNotification(
                        for: item,
                        currencyCode: preferences.currencyCode,
                        enabled: preferences.notificationsEnabled
                    )
                    processedCount += 1
                }
            }
        }

        try? context.save()

        let updatedItems = (try? context.fetch(FetchDescriptor<ImpulseItem>())) ?? Array(byID.values)
        WidgetSnapshotStore.sync(
            items: updatedItems,
            preferences: preferences,
            overrideDirectory: overrideDirectory,
            reloadWidgets: reloadWidgets
        )

        return processedCount
    }
}
