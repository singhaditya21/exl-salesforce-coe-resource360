import Foundation
import SwiftData
import XCTest
@testable import ImpulsePause

final class ImpulsePauseDomainTests: XCTestCase {

    func testWorkHoursSalaryHelpersAndSmartCooldownTiers() {
        var prefs = PausePreferences(
            hourlyRate: 40.0,
            currencyCode: "USD",
            defaultDurationHours: 72,
            useSmartTiers: true,
            notificationsEnabled: true,
            hideAmountsOnLaunch: false,
            savingsGoalTitle: "Vacation",
            savingsGoalAmount: 1000.0
        )

        XCTAssertEqual(prefs.workHours(for: 180), 4.5, accuracy: 0.001)
        XCTAssertEqual(prefs.formattedWorkHours(for: 180), "4.5 hrs of work")
        XCTAssertEqual(prefs.formattedWorkHours(for: 20), "30m of work")
        XCTAssertEqual(PausePreferences.hourlyRateFromMonthlyTakeHome(6932.8), 40.0, accuracy: 1.0)
        XCTAssertEqual(PausePreferences.hourlyRateFromAnnualTakeHome(90_000), 45.0, accuracy: 0.1)

        XCTAssertEqual(prefs.suggestedDurationHours(for: 35), 24)
        XCTAssertEqual(prefs.suggestedDurationHours(for: 50), 72)
        XCTAssertEqual(prefs.suggestedDurationHours(for: 200), 72)
        XCTAssertEqual(prefs.suggestedDurationHours(for: 349), 168)
        XCTAssertEqual(prefs.suggestedDurationHours(for: 799), 720)

        XCTAssertEqual(prefs.goalProgressFraction(totalSaved: 450) ?? 0, 0.45, accuracy: 0.001)
        XCTAssertEqual(prefs.goalProgressPercent(totalSaved: 450), 45)

        prefs.useSmartTiers = false
        prefs.defaultDurationHours = 24
        prefs.savingsGoalAmount = 0
        XCTAssertEqual(prefs.suggestedDurationHours(for: 799), 24)
        XCTAssertNil(prefs.goalProgressFraction(totalSaved: 450))
    }

    func testItemLifecycleTransitionsEditAndSnooze() {
        let start = Date(timeIntervalSince1970: 1_700_000_000)
        let item = ImpulseItem(
            title: "Noise-Cancelling Headphones",
            price: Decimal(string: "249.50")!,
            category: .tech,
            trigger: .saleFomo,
            createdAt: start,
            durationHours: 72
        )

        XCTAssertEqual(item.priceCents, 24_950)
        XCTAssertEqual(item.price, Decimal(string: "249.50"))
        XCTAssertEqual(item.displayState(at: start.addingTimeInterval(36 * 3600)), .cooling)
        XCTAssertEqual(item.progressFraction(at: start.addingTimeInterval(36 * 3600)), 0.5, accuracy: 0.001)

        // Editing title, price, and custom duration while cooling adjusts targetUnlockAt
        item.updateDetails(
            title: "Studio Headphones",
            price: 300,
            category: .hobbies,
            trigger: .lateNight,
            durationHours: 96,
            notes: "Updated model",
            photoData: nil
        )
        XCTAssertEqual(item.title, "Studio Headphones")
        XCTAssertEqual(item.price, 300)
        XCTAssertEqual(item.category, .hobbies)
        XCTAssertFalse(item.isReadyToDecide(at: start.addingTimeInterval(72 * 3600)))
        XCTAssertTrue(item.isReadyToDecide(at: start.addingTimeInterval(96 * 3600)))

        let after96h = start.addingTimeInterval(96 * 3600)
        item.snooze(hours: 48, at: after96h)
        XCTAssertEqual(item.snoozeCount, 1)
        XCTAssertFalse(item.isReadyToDecide(at: after96h.addingTimeInterval(12 * 3600)))

        // Buying before snoozed deadline records Bought Early
        item.markBought(at: after96h.addingTimeInterval(12 * 3600))
        XCTAssertEqual(item.status, .boughtEarly)

        // Reopening and buying after unlock records Mindful Buy
        let reopenTime = after96h.addingTimeInterval(20 * 3600)
        item.reopen(durationHours: 24, at: reopenTime)
        item.markBought(at: reopenTime.addingTimeInterval(25 * 3600))
        XCTAssertEqual(item.status, .boughtMindfully)
    }

    func testInsightsCalculatorStreaksGoalsAndAggregations() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = Date(timeIntervalSince1970: 1_750_000_000)

        let prefs = PausePreferences(
            hourlyRate: 50.0,
            currencyCode: "USD",
            defaultDurationHours: 72,
            useSmartTiers: true,
            notificationsEnabled: true,
            hideAmountsOnLaunch: false,
            savingsGoalTitle: "Emergency Buffer",
            savingsGoalAmount: 600.0
        )

        let items = [
            ImpulseItem(
                title: "First Skip",
                price: 120,
                category: .home,
                trigger: .bored,
                createdAt: now.addingTimeInterval(-20 * 86_400),
                durationHours: 72,
                status: .skipped,
                resolvedAt: now.addingTimeInterval(-17 * 86_400)
            ),
            ImpulseItem(
                title: "Mindful Monitor Arm",
                price: 100,
                category: .tech,
                trigger: .upgrade,
                createdAt: now.addingTimeInterval(-15 * 86_400),
                durationHours: 72,
                status: .boughtMindfully,
                resolvedAt: now.addingTimeInterval(-12 * 86_400)
            ),
            ImpulseItem(
                title: "Skipped Jacket",
                price: 200,
                category: .apparel,
                trigger: .saleFomo,
                createdAt: now.addingTimeInterval(-6 * 86_400),
                durationHours: 72,
                status: .skipped,
                resolvedAt: now.addingTimeInterval(-3 * 86_400)
            ),
            ImpulseItem(
                title: "Skipped Gadget",
                price: 100,
                category: .tech,
                trigger: .lateNight,
                createdAt: now.addingTimeInterval(-4 * 86_400),
                durationHours: 24,
                status: .skipped,
                resolvedAt: now.addingTimeInterval(-1 * 86_400)
            )
        ]

        let summary = InsightsCalculator.summarize(items: items, preferences: prefs, now: now, calendar: calendar)
        XCTAssertEqual(summary.totalSaved, 420)
        XCTAssertEqual(summary.totalMindfulSpent, 100)
        XCTAssertEqual(summary.workHoursReclaimed, 8.4, accuracy: 0.001)
        XCTAssertEqual(summary.skipRatePercent, 75)
        XCTAssertEqual(summary.currentSkipStreak, 2)
        XCTAssertEqual(summary.longestSkipStreak, 2)
        XCTAssertEqual(summary.goalProgressPercent, 70)
        XCTAssertEqual(summary.monthlyPoints.count, 12)
    }

    @MainActor
    func testIdempotentBackupRestoreAndWidgetSnapshotSync() async throws {
        let scheduler = MockNotificationScheduler()
        let now = Date.now
        let item1 = ImpulseItem(
            title: "Espresso Scale",
            price: 75,
            category: .home,
            trigger: .socialMedia,
            createdAt: now,
            durationHours: 72
        )
        let item2 = ImpulseItem(
            title: "Old Skipped Coat",
            price: 220,
            category: .apparel,
            trigger: .saleFomo,
            createdAt: now.addingTimeInterval(-5 * 86_400),
            durationHours: 72,
            status: .skipped,
            resolvedAt: now.addingTimeInterval(-2 * 86_400)
        )

        await scheduler.scheduleUnlockNotification(for: item1, currencyCode: "USD", enabled: true)
        XCTAssertNotNil(scheduler.scheduledUnlockDates[item1.id])
        scheduler.cancelNotification(for: item1.id)
        XCTAssertNil(scheduler.scheduledUnlockDates[item1.id])

        // Test JSON Export -> In-Memory SwiftData Restore -> Re-import Idempotency
        let backup = ImpulseBackupDocument(items: [item1, item2], preferences: .standard, exportedAt: now)
        let jsonData = try backup.encodeJSONData()

        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: ImpulseItem.self, configurations: config)
        let suiteDefaults = UserDefaults(suiteName: "ImpulsePauseTestsSuite")!
        suiteDefaults.removePersistentDomain(forName: "ImpulsePauseTestsSuite")

        let firstImport = try ImpulseBackupDocument.restore(
            from: jsonData,
            into: container.mainContext,
            restorePreferences: true,
            defaults: suiteDefaults
        )
        XCTAssertEqual(firstImport.insertedCount, 2)
        XCTAssertEqual(firstImport.updatedCount, 0)

        let secondImport = try ImpulseBackupDocument.restore(
            from: jsonData,
            into: container.mainContext,
            restorePreferences: true,
            defaults: suiteDefaults
        )
        XCTAssertEqual(secondImport.insertedCount, 0)
        XCTAssertEqual(secondImport.updatedCount, 2)

        let allRestored = try container.mainContext.fetch(FetchDescriptor<ImpulseItem>())
        XCTAssertEqual(allRestored.count, 2)

        // Test WidgetSnapshotStore disk sync & reload
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let synced = WidgetSnapshotStore.sync(
            items: [item1, item2],
            preferences: .standard,
            now: now,
            overrideDirectory: tempDir,
            reloadWidgets: false
        )
        let loaded = WidgetSnapshotStore.load(overrideDirectory: tempDir)
        XCTAssertEqual(loaded.coolingCount, 1)
        XCTAssertEqual(loaded.currentSkipStreak, 1)
        XCTAssertEqual(loaded.topItems.first?.title, "Espresso Scale")
        XCTAssertEqual(loaded.formattedTotalSaved, synced.formattedTotalSaved)
        try? FileManager.default.removeItem(at: tempDir)
    }
}
