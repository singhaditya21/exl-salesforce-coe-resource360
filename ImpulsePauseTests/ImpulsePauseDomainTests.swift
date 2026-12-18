import Foundation
import SwiftData
import XCTest
@testable import ImpulsePause

final class ImpulsePauseDomainTests: XCTestCase {

    func testWorkHoursCompoundingAndMultiGoalBuckets() {
        let buckets = [
            GoalBucket(title: "Freedom Buffer", targetAmount: 300),
            GoalBucket(title: "Trip Fund", targetAmount: 500)
        ]
        var prefs = PausePreferences(
            hourlyRate: 40.0,
            currencyCode: "USD",
            defaultDurationHours: 72,
            useSmartTiers: true,
            notificationsEnabled: true,
            hideAmountsOnLaunch: false,
            savingsGoalTitle: "Freedom Buffer",
            savingsGoalAmount: 300.0,
            annualReturnRatePercent: 8.0,
            compoundingYears: 10,
            monthlyDiscretionaryCap: 400.0,
            requirePreBuyRealityCheck: true,
            requireBiometricLock: false,
            goalBuckets: buckets
        )

        XCTAssertEqual(prefs.workHours(for: 180), 4.5, accuracy: 0.001)
        XCTAssertEqual(prefs.compoundedFutureValue(for: 250), 540)

        let allocations = prefs.allocateAcrossBuckets(totalSaved: 450)
        XCTAssertEqual(allocations.count, 2)
        XCTAssertTrue(allocations[0].isCompleted)
        XCTAssertEqual(allocations[0].fundedAmount, 300, accuracy: 0.01)
        XCTAssertFalse(allocations[1].isCompleted)
        XCTAssertEqual(allocations[1].fundedAmount, 150, accuracy: 0.01)
        XCTAssertEqual(allocations[1].progressFraction, 0.30, accuracy: 0.001)

        prefs.useSmartTiers = false
        prefs.defaultDurationHours = 24
        XCTAssertEqual(prefs.suggestedDurationHours(for: 799), 24)
    }

    func testPriceTextParserOCRAndShareExtraction() {
        let shelfLines = [
            "SPECIAL OFFER",
            "Sony Wireless Headphones",
            "$249.99",
            "https://example.com/headphones"
        ]
        let parsed = PriceTextParser.parse(lines: shelfLines)
        XCTAssertEqual(parsed.price, Decimal(string: "249.99"))
        XCTAssertEqual(parsed.suggestedTitle, "Sony Wireless Headphones")

        let rupeeTag = PriceTextParser.parse(rawText: "Espresso Tamper Pro\n₹2,499")
        XCTAssertEqual(rupeeTag.price, 2499)
        XCTAssertEqual(rupeeTag.suggestedTitle, "Espresso Tamper Pro")
    }

    func testInsightsMonthlyCapAndWorthItScore() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = Date(timeIntervalSince1970: 1_750_000_000)

        let prefs = PausePreferences.standard
        let items = [
            ImpulseItem(
                title: "Skipped Jacket",
                price: 250,
                category: .apparel,
                trigger: .saleFomo,
                createdAt: now.addingTimeInterval(-5 * 86_400),
                durationHours: 72,
                status: .skipped,
                resolvedAt: now.addingTimeInterval(-2 * 86_400)
            ),
            ImpulseItem(
                title: "Loved Monitor Arm",
                price: 120,
                category: .tech,
                trigger: .upgrade,
                createdAt: now.addingTimeInterval(-6 * 86_400),
                durationHours: 72,
                status: .boughtMindfully,
                resolvedAt: now.addingTimeInterval(-2 * 86_400),
                purchaseReflection: .worthIt
            ),
            ImpulseItem(
                title: "Regretted Late-Night Gadget",
                price: 80,
                category: .tech,
                trigger: .lateNight,
                createdAt: now.addingTimeInterval(-3 * 86_400),
                durationHours: 72,
                status: .boughtEarly,
                resolvedAt: now.addingTimeInterval(-1 * 86_400),
                purchaseReflection: .regretted
            )
        ]

        let summary = InsightsCalculator.summarize(items: items, preferences: prefs, now: now, calendar: calendar)
        XCTAssertEqual(summary.totalSaved, 250)
        XCTAssertEqual(summary.compoundedTotalSaved, 540)
        XCTAssertEqual(summary.spentThisMonth, 200)
        XCTAssertEqual(summary.monthlyCapRemaining, 200)
        XCTAssertFalse(summary.isOverMonthlyCap)
        XCTAssertEqual(summary.worthItCount, 1)
        XCTAssertEqual(summary.regrettedCount, 1)
        XCTAssertEqual(summary.worthItScorePercent, 50)
    }

    @MainActor
    func testSharedInboxIngestionFromShareExtensionAndInteractiveWidget() async throws {
        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: ImpulseItem.self, configurations: config)
        let context = container.mainContext
        let scheduler = MockNotificationScheduler()

        let existingReady = ImpulseItem(
            title: "Ready Widget Item",
            price: 90,
            category: .home,
            trigger: .bored,
            createdAt: .now.addingTimeInterval(-80 * 3600),
            durationHours: 72
        )
        context.insert(existingReady)
        try context.save()

        let sharedNewID = UUID()
        SharedInboxStore.enqueueSharedImpulse(
            PendingSharedImpulse(
                id: sharedNewID,
                title: "Safari Shared Backpack",
                priceCents: 14_500,
                categoryRaw: ItemCategory.apparel.rawValue,
                triggerRaw: ImpulseTrigger.socialMedia.rawValue,
                durationHours: 72,
                notes: "From Safari Share Sheet",
                sourceURLString: "https://example.com/backpack",
                createdAt: .now
            ),
            overrideDirectory: tempDir
        )
        SharedInboxStore.enqueueWidgetAction(
            .skipItem(id: existingReady.id, actedAt: .now),
            overrideDirectory: tempDir
        )

        let processed = await SharedInboxStore.drainIntoSwiftData(
            context: context,
            preferences: .standard,
            scheduler: scheduler,
            overrideDirectory: tempDir,
            reloadWidgets: false
        )
        XCTAssertEqual(processed, 2)

        let allItems = try context.fetch(FetchDescriptor<ImpulseItem>())
        XCTAssertEqual(allItems.count, 2)
        XCTAssertEqual(existingReady.status, .skipped)
        XCTAssertNotNil(scheduler.scheduledUnlockDates[sharedNewID])
        XCTAssertTrue(SharedInboxStore.loadQueue(overrideDirectory: tempDir).pendingImpulses.isEmpty)
    }

    @MainActor
    func testPostPurchaseReflectionNotificationAndBackupV2RoundTrip() async throws {
        let scheduler = MockNotificationScheduler()
        let now = Date.now
        let boughtItem = ImpulseItem(
            title: "Mechanical Watch",
            price: 350,
            category: .apparel,
            trigger: .saleFomo,
            createdAt: now.addingTimeInterval(-80 * 3600),
            durationHours: 72,
            status: .boughtMindfully,
            resolvedAt: now,
            sourceURLString: "https://example.com/watch"
        )

        await scheduler.schedulePostPurchaseReflection(for: boughtItem, enabled: true)
        XCTAssertNotNil(scheduler.scheduledReflectionDates[boughtItem.id])

        boughtItem.recordReflection(.worthIt, at: now)
        let backup = ImpulseBackupDocument(items: [boughtItem], preferences: .standard, exportedAt: now)
        let jsonData = try backup.encodeJSONData()

        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try ModelContainer(for: ImpulseItem.self, configurations: config)
        let suiteDefaults = UserDefaults(suiteName: "ImpulsePauseV2Tests")!
        suiteDefaults.removePersistentDomain(forName: "ImpulsePauseV2Tests")

        let result = try ImpulseBackupDocument.restore(
            from: jsonData,
            into: container.mainContext,
            restorePreferences: true,
            defaults: suiteDefaults
        )
        XCTAssertEqual(result.insertedCount, 1)

        let restored = try container.mainContext.fetch(FetchDescriptor<ImpulseItem>()).first
        XCTAssertEqual(restored?.sourceURLString, "https://example.com/watch")
        XCTAssertEqual(restored?.purchaseReflection, .worthIt)
    }

    @MainActor
    func testSmartReviewPromptPolicyWalkAwayTimerAndSupporterStore() {
        let suiteName = "ImpulsePauseReviewTests"
        let defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)

        let dayZero = Date(timeIntervalSince1970: 1_760_000_000)

        XCTAssertFalse(ReviewPromptPolicy.shouldRequestReview(totalSkippedCount: 1, now: dayZero, defaults: defaults))
        XCTAssertFalse(ReviewPromptPolicy.shouldRequestReview(totalSkippedCount: 2, now: dayZero, defaults: defaults))
        XCTAssertTrue(ReviewPromptPolicy.shouldRequestReview(totalSkippedCount: 3, now: dayZero, defaults: defaults))

        ReviewPromptPolicy.recordPromptShown(milestone: 3, now: dayZero, defaults: defaults)
        XCTAssertFalse(ReviewPromptPolicy.shouldRequestReview(totalSkippedCount: 3, now: dayZero, defaults: defaults))

        // Milestone 10 reached after only 15 days -> throttled by 90-day cooldown
        let day15 = dayZero.addingTimeInterval(15 * 86_400)
        XCTAssertFalse(ReviewPromptPolicy.shouldRequestReview(totalSkippedCount: 10, now: day15, defaults: defaults))

        // Milestone 10 reached after 95 days -> allowed
        let day95 = dayZero.addingTimeInterval(95 * 86_400)
        XCTAssertTrue(ReviewPromptPolicy.shouldRequestReview(totalSkippedCount: 10, now: day95, defaults: defaults))

        // 30-Minute Walk-Away item precision check
        let walkStart = Date(timeIntervalSince1970: 1_760_100_000)
        let walkItem = ImpulseItem(
            title: "In-Store Temptation",
            price: 85,
            category: .apparel,
            trigger: .saleFomo,
            createdAt: walkStart,
            durationHours: 1,
            customTargetUnlockAt: walkStart.addingTimeInterval(30 * 60)
        )
        XCTAssertEqual(walkItem.remainingSeconds(at: walkStart.addingTimeInterval(15 * 60)), 900, accuracy: 0.1)
        XCTAssertEqual(walkItem.progressFraction(at: walkStart.addingTimeInterval(15 * 60)), 0.5, accuracy: 0.001)
        XCTAssertTrue(walkItem.isReadyToDecide(at: walkStart.addingTimeInterval(30 * 60)))

        // StoreKit 2 SupporterStore initialization check
        let store = SupporterStore(defaults: defaults, startListener: false)
        XCTAssertFalse(store.hasLifetimeSupporterBadge)
        XCTAssertEqual(SupporterStore.ProductID.all.count, 3)
    }
}
