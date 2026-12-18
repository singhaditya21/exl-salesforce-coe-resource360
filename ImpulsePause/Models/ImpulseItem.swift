import Foundation
import SwiftData

@Model
final class ImpulseItem {
    var id: UUID
    var title: String
    var priceCents: Int64
    var categoryRaw: String
    var triggerRaw: String
    var createdAt: Date
    var cooldownStartedAt: Date
    var targetUnlockAt: Date
    var initialDurationHours: Int
    var snoozeCount: Int
    var statusRaw: String
    var resolvedAt: Date?
    var notes: String
    var sourceURLString: String?
    var purchaseReflectionRaw: String?
    var reflectionRecordedAt: Date?
    @Attribute(.externalStorage) var photoData: Data?

    init(
        id: UUID = UUID(),
        title: String,
        price: Decimal,
        category: ItemCategory = .other,
        trigger: ImpulseTrigger = .saleFomo,
        createdAt: Date = .now,
        durationHours: Int = 72,
        snoozeCount: Int = 0,
        status: ResolutionStatus = .cooling,
        resolvedAt: Date? = nil,
        notes: String = "",
        sourceURLString: String? = nil,
        purchaseReflection: PurchaseReflection? = nil,
        reflectionRecordedAt: Date? = nil,
        photoData: Data? = nil,
        customTargetUnlockAt: Date? = nil
    ) {
        self.id = id
        self.title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        self.priceCents = Self.cents(from: price)
        self.categoryRaw = category.rawValue
        self.triggerRaw = trigger.rawValue
        self.createdAt = createdAt
        self.cooldownStartedAt = createdAt
        let clampedHours = max(1, durationHours)
        self.initialDurationHours = clampedHours
        self.targetUnlockAt = customTargetUnlockAt ?? createdAt.addingTimeInterval(TimeInterval(clampedHours) * 3600.0)
        self.snoozeCount = max(0, snoozeCount)
        self.statusRaw = status.rawValue
        self.resolvedAt = resolvedAt
        self.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        self.sourceURLString = sourceURLString
        self.purchaseReflectionRaw = purchaseReflection?.rawValue
        self.reflectionRecordedAt = reflectionRecordedAt
        self.photoData = photoData
    }

    convenience init(exportRecord: ImpulseItemExportRecord) {
        let price = Decimal(exportRecord.priceCents) / Decimal(100)
        let category = ItemCategory(rawValue: exportRecord.category) ?? .other
        let trigger = ImpulseTrigger(rawValue: exportRecord.trigger) ?? .saleFomo
        let status = ResolutionStatus(rawValue: exportRecord.status) ?? .cooling
        let reflection = exportRecord.purchaseReflection.flatMap(PurchaseReflection.init(rawValue:))
        self.init(
            id: exportRecord.id,
            title: exportRecord.title,
            price: price,
            category: category,
            trigger: trigger,
            createdAt: exportRecord.createdAt,
            durationHours: exportRecord.initialDurationHours,
            snoozeCount: exportRecord.snoozeCount,
            status: status,
            resolvedAt: exportRecord.resolvedAt,
            notes: exportRecord.notes,
            sourceURLString: exportRecord.sourceURLString,
            purchaseReflection: reflection,
            reflectionRecordedAt: exportRecord.reflectionRecordedAt,
            photoData: nil,
            customTargetUnlockAt: exportRecord.targetUnlockAt
        )
    }

    static func cents(from decimal: Decimal) -> Int64 {
        let scaled = (decimal as NSDecimalNumber).multiplying(byPowerOf10: 2)
        let rounded = scaled.rounding(accordingToBehavior: nil)
        return max(0, rounded.int64Value)
    }

    var price: Decimal {
        get { Decimal(priceCents) / Decimal(100) }
        set { priceCents = Self.cents(from: newValue) }
    }

    var priceDouble: Double {
        Double(priceCents) / 100.0
    }

    var category: ItemCategory {
        get { ItemCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }

    var trigger: ImpulseTrigger {
        get { ImpulseTrigger(rawValue: triggerRaw) ?? .saleFomo }
        set { triggerRaw = newValue.rawValue }
    }

    var status: ResolutionStatus {
        get { ResolutionStatus(rawValue: statusRaw) ?? .cooling }
        set { statusRaw = newValue.rawValue }
    }

    var purchaseReflection: PurchaseReflection? {
        get { purchaseReflectionRaw.flatMap(PurchaseReflection.init(rawValue:)) }
        set { purchaseReflectionRaw = newValue?.rawValue }
    }

    var activeCooldownWindowHours: Int {
        let interval = targetUnlockAt.timeIntervalSince(cooldownStartedAt)
        return max(1, Int((interval / 3600.0).rounded()))
    }

    func displayState(at now: Date = .now) -> ItemDisplayState {
        switch status {
        case .cooling:
            return now >= targetUnlockAt ? .readyToDecide : .cooling
        case .skipped:
            return .skipped
        case .boughtMindfully:
            return .boughtMindfully
        case .boughtEarly:
            return .boughtEarly
        }
    }

    func isReadyToDecide(at now: Date = .now) -> Bool {
        displayState(at: now) == .readyToDecide
    }

    var isActiveInVault: Bool {
        status == .cooling
    }

    func remainingSeconds(at now: Date = .now) -> TimeInterval {
        guard status == .cooling else { return 0 }
        return max(0, targetUnlockAt.timeIntervalSince(now))
    }

    func progressFraction(at now: Date = .now) -> Double {
        guard status == .cooling else { return 1.0 }
        let totalWindow = targetUnlockAt.timeIntervalSince(cooldownStartedAt)
        guard totalWindow > 0 else { return 1.0 }
        let elapsed = now.timeIntervalSince(cooldownStartedAt)
        return min(1.0, max(0.0, elapsed / totalWindow))
    }

    func updateDetails(
        title: String,
        price: Decimal,
        category: ItemCategory,
        trigger: ImpulseTrigger,
        durationHours: Int? = nil,
        notes: String,
        sourceURLString: String? = nil,
        photoData: Data?
    ) {
        let cleanedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanedTitle.isEmpty {
            self.title = cleanedTitle
        }
        self.price = price
        self.category = category
        self.trigger = trigger
        self.notes = notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if let sourceURLString {
            let trimmedURL = sourceURLString.trimmingCharacters(in: .whitespacesAndNewlines)
            self.sourceURLString = trimmedURL.isEmpty ? nil : trimmedURL
        }
        self.photoData = photoData

        if let durationHours, status == .cooling {
            let clamped = max(1, durationHours)
            self.initialDurationHours = clamped
            self.targetUnlockAt = self.cooldownStartedAt.addingTimeInterval(TimeInterval(clamped) * 3600.0)
        }
    }

    func apply(exportRecord: ImpulseItemExportRecord) {
        self.title = exportRecord.title
        self.priceCents = exportRecord.priceCents
        self.categoryRaw = exportRecord.category
        self.triggerRaw = exportRecord.trigger
        self.createdAt = exportRecord.createdAt
        self.targetUnlockAt = exportRecord.targetUnlockAt
        self.initialDurationHours = exportRecord.initialDurationHours
        self.snoozeCount = exportRecord.snoozeCount
        self.statusRaw = exportRecord.status
        self.resolvedAt = exportRecord.resolvedAt
        self.notes = exportRecord.notes
        self.sourceURLString = exportRecord.sourceURLString
        self.purchaseReflectionRaw = exportRecord.purchaseReflection
        self.reflectionRecordedAt = exportRecord.reflectionRecordedAt
    }

    func markSkipped(at now: Date = .now) {
        status = .skipped
        resolvedAt = now
        purchaseReflection = nil
        reflectionRecordedAt = nil
    }

    func markBought(at now: Date = .now) {
        if now >= targetUnlockAt {
            status = .boughtMindfully
        } else {
            status = .boughtEarly
        }
        resolvedAt = now
    }

    func recordReflection(_ reflection: PurchaseReflection?, at now: Date = .now) {
        purchaseReflection = reflection
        reflectionRecordedAt = reflection == nil ? nil : now
    }

    func snooze(hours: Int, at now: Date = .now) {
        let extensionHours = max(1, hours)
        status = .cooling
        resolvedAt = nil
        snoozeCount += 1
        cooldownStartedAt = now
        targetUnlockAt = now.addingTimeInterval(TimeInterval(extensionHours) * 3600.0)
    }

    func reopen(durationHours: Int, at now: Date = .now) {
        let clampedHours = max(1, durationHours)
        status = .cooling
        resolvedAt = nil
        purchaseReflection = nil
        reflectionRecordedAt = nil
        cooldownStartedAt = now
        targetUnlockAt = now.addingTimeInterval(TimeInterval(clampedHours) * 3600.0)
    }

    static func sampleItems(relativeTo now: Date = .now) -> [ImpulseItem] {
        [
            ImpulseItem(
                title: "Mechanical Keycap Set",
                price: 129,
                category: .tech,
                trigger: .lateNight,
                createdAt: now.addingTimeInterval(-76 * 3600),
                durationHours: 72,
                notes: "Saw a desk setup reel at midnight—already own two working keyboards."
            ),
            ImpulseItem(
                title: "Trail Running Vest",
                price: 145,
                category: .apparel,
                trigger: .saleFomo,
                createdAt: now.addingTimeInterval(-28 * 3600),
                durationHours: 72,
                notes: "20% weekend promo banner. Checking if I actually run trails enough first."
            ),
            ImpulseItem(
                title: "Compact Espresso Grinder",
                price: 260,
                category: .home,
                trigger: .socialMedia,
                createdAt: now.addingTimeInterval(-36 * 3600),
                durationHours: 168,
                notes: "Looks sleek, waiting 7 days to see if hand-grinding still bothers me."
            ),
            ImpulseItem(
                title: "Limited Sneaker Drop",
                price: 210,
                category: .apparel,
                trigger: .saleFomo,
                createdAt: now.addingTimeInterval(-14 * 24 * 3600),
                durationHours: 72,
                status: .skipped,
                resolvedAt: now.addingTimeInterval(-11 * 24 * 3600),
                notes: "Urge completely faded after 3 days."
            ),
            ImpulseItem(
                title: "Smart Temperature Mug",
                price: 150,
                category: .home,
                trigger: .bored,
                createdAt: now.addingTimeInterval(-38 * 24 * 3600),
                durationHours: 72,
                status: .skipped,
                resolvedAt: now.addingTimeInterval(-35 * 24 * 3600),
                notes: "Insulated tumbler already keeps coffee hot."
            ),
            ImpulseItem(
                title: "Titanium EDC Flashlight",
                price: 95,
                category: .hobbies,
                trigger: .lateNight,
                createdAt: now.addingTimeInterval(-64 * 24 * 3600),
                durationHours: 72,
                status: .skipped,
                resolvedAt: now.addingTimeInterval(-61 * 24 * 3600),
                notes: "Phone flashlight does 99% of what I need."
            ),
            ImpulseItem(
                title: "USB-C Travel Dock",
                price: 65,
                category: .tech,
                trigger: .upgrade,
                createdAt: now.addingTimeInterval(-8 * 24 * 3600),
                durationHours: 72,
                status: .boughtMindfully,
                resolvedAt: now.addingTimeInterval(-5 * 24 * 3600),
                notes: "Still needed it for conference monitor hookups after waiting 72h.",
                purchaseReflection: .worthIt,
                reflectionRecordedAt: now.addingTimeInterval(-1 * 24 * 3600)
            )
        ]
    }
}
