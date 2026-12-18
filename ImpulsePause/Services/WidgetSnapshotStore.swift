import Foundation
import WidgetKit

struct WidgetActiveItemSnapshot: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let title: String
    let formattedPrice: String
    let categorySymbol: String
    let targetUnlockAt: Date
    let isReady: Bool
}

struct WidgetVaultSnapshot: Codable, Equatable, Sendable {
    let updatedAt: Date
    let formattedTotalSaved: String
    let formattedSavedThisMonth: String
    let formattedHoursReclaimed: String
    let skipRatePercent: Int
    let currentSkipStreak: Int
    let readyCount: Int
    let coolingCount: Int
    let goalTitle: String?
    let goalProgressFraction: Double?
    let topItems: [WidgetActiveItemSnapshot]

    static let empty = WidgetVaultSnapshot(
        updatedAt: .now,
        formattedTotalSaved: "$0",
        formattedSavedThisMonth: "$0",
        formattedHoursReclaimed: "0 hrs",
        skipRatePercent: 0,
        currentSkipStreak: 0,
        readyCount: 0,
        coolingCount: 0,
        goalTitle: nil,
        goalProgressFraction: nil,
        topItems: []
    )
}

enum WidgetSnapshotStore {
    static let appGroupIdentifier = "group.com.adityasingh.ImpulsePause"
    static let fileName = "widget-vault-snapshot.json"

    static func snapshotFileURL(overrideDirectory: URL? = nil) -> URL? {
        if let overrideDirectory {
            return overrideDirectory.appendingPathComponent(fileName)
        }
        if let groupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier) {
            return groupURL.appendingPathComponent(fileName)
        }
        return FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent(fileName)
    }

    static func buildSnapshot(
        items: [ImpulseItem],
        preferences: PausePreferences,
        now: Date = .now
    ) -> WidgetVaultSnapshot {
        let summary = InsightsCalculator.summarize(items: items, preferences: preferences, now: now)
        let activeSorted = items
            .filter { $0.isActiveInVault }
            .sorted { $0.targetUnlockAt < $1.targetUnlockAt }
            .prefix(3)
            .map { item in
                WidgetActiveItemSnapshot(
                    id: item.id,
                    title: item.title,
                    formattedPrice: PauseFormatters.currency(item.price, currencyCode: preferences.currencyCode),
                    categorySymbol: item.category.symbolName,
                    targetUnlockAt: item.targetUnlockAt,
                    isReady: item.isReadyToDecide(at: now)
                )
            }

        return WidgetVaultSnapshot(
            updatedAt: now,
            formattedTotalSaved: PauseFormatters.currency(summary.totalSaved, currencyCode: preferences.currencyCode),
            formattedSavedThisMonth: PauseFormatters.currency(summary.savedThisMonth, currencyCode: preferences.currencyCode),
            formattedHoursReclaimed: PauseFormatters.hoursSummary(summary.workHoursReclaimed),
            skipRatePercent: summary.skipRatePercent,
            currentSkipStreak: summary.currentSkipStreak,
            readyCount: summary.readyToDecideCount,
            coolingCount: summary.coolingCount,
            goalTitle: preferences.savingsGoalAmount > 0 ? preferences.savingsGoalTitle : nil,
            goalProgressFraction: summary.goalProgressFraction,
            topItems: Array(activeSorted)
        )
    }

    @discardableResult
    static func sync(
        items: [ImpulseItem],
        preferences: PausePreferences,
        now: Date = .now,
        overrideDirectory: URL? = nil,
        reloadWidgets: Bool = true
    ) -> WidgetVaultSnapshot {
        let snapshot = buildSnapshot(items: items, preferences: preferences, now: now)
        if let url = snapshotFileURL(overrideDirectory: overrideDirectory) {
            try? FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            if let data = try? encoder.encode(snapshot) {
                try? data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            }
        }
        if reloadWidgets {
            WidgetCenter.shared.reloadAllTimelines()
        }
        return snapshot
    }

    static func load(overrideDirectory: URL? = nil) -> WidgetVaultSnapshot {
        guard let url = snapshotFileURL(overrideDirectory: overrideDirectory),
              let data = try? Data(contentsOf: url) else {
            return .empty
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode(WidgetVaultSnapshot.self, from: data)) ?? .empty
    }
}
