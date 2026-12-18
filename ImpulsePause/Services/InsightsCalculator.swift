import Foundation

struct MonthlyOutcomePoint: Identifiable, Equatable, Sendable {
    enum Series: String, Sendable {
        case saved = "Saved"
        case bought = "Bought"
    }

    var id: String { "\(monthLabel)-\(series.rawValue)" }
    let monthStart: Date
    let monthLabel: String
    let series: Series
    let amount: Double
}

struct TriggerBreakdown: Identifiable, Equatable, Sendable {
    var id: ImpulseTrigger { trigger }
    let trigger: ImpulseTrigger
    let totalCount: Int
    let skippedCount: Int
    let resolvedCount: Int
    let savedAmount: Decimal
    let totalUrgeAmount: Decimal

    var skipRatePercent: Int {
        guard resolvedCount > 0 else { return 0 }
        return Int((Double(skippedCount) / Double(resolvedCount) * 100.0).rounded())
    }
}

struct CategoryBreakdown: Identifiable, Equatable, Sendable {
    var id: ItemCategory { category }
    let category: ItemCategory
    let totalCount: Int
    let skippedCount: Int
    let resolvedCount: Int
    let savedAmount: Decimal
    let totalUrgeAmount: Decimal

    var skipRatePercent: Int {
        guard resolvedCount > 0 else { return 0 }
        return Int((Double(skippedCount) / Double(resolvedCount) * 100.0).rounded())
    }
}

struct InsightsSummary: Equatable, Sendable {
    let totalSaved: Decimal
    let compoundedTotalSaved: Decimal
    let savedThisMonth: Decimal
    let spentThisMonth: Decimal
    let monthlyCapRemaining: Decimal?
    let monthlyCapProgressFraction: Double?
    let isOverMonthlyCap: Bool
    let totalMindfulSpent: Decimal
    let totalEarlySpent: Decimal
    let averageUrgePrice: Decimal
    let workHoursReclaimed: Double
    let skipRatePercent: Int
    let skippedCount: Int
    let resolvedCount: Int
    let coolingCount: Int
    let readyToDecideCount: Int
    let currentSkipStreak: Int
    let longestSkipStreak: Int
    let worthItCount: Int
    let regrettedCount: Int
    let pendingReflectionCount: Int
    let worthItScorePercent: Int?
    let goalProgressFraction: Double?
    let goalProgressPercent: Int?
    let bucketAllocations: [GoalBucketAllocation]
    let monthlyPoints: [MonthlyOutcomePoint]
    let triggerBreakdowns: [TriggerBreakdown]
    let categoryBreakdowns: [CategoryBreakdown]
}

enum InsightsCalculator {
    static func summarize(
        items: [ImpulseItem],
        preferences: PausePreferences,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> InsightsSummary {
        var totalSaved: Decimal = 0
        var savedThisMonth: Decimal = 0
        var spentThisMonth: Decimal = 0
        var totalMindfulSpent: Decimal = 0
        var totalEarlySpent: Decimal = 0
        var totalAllPrices: Decimal = 0
        var skippedCount = 0
        var resolvedCount = 0
        var coolingCount = 0
        var readyCount = 0
        var worthItCount = 0
        var regrettedCount = 0
        var pendingReflectionCount = 0

        let currentMonthComponents = calendar.dateComponents([.year, .month], from: now)

        for item in items {
            totalAllPrices += item.price
            let refDate = item.resolvedAt ?? item.createdAt
            let comps = calendar.dateComponents([.year, .month], from: refDate)
            let isThisMonth = (comps.year == currentMonthComponents.year && comps.month == currentMonthComponents.month)

            switch item.displayState(at: now) {
            case .cooling:
                coolingCount += 1
            case .readyToDecide:
                readyCount += 1
            case .skipped:
                skippedCount += 1
                resolvedCount += 1
                totalSaved += item.price
                if isThisMonth {
                    savedThisMonth += item.price
                }
            case .boughtMindfully:
                resolvedCount += 1
                totalMindfulSpent += item.price
                if isThisMonth {
                    spentThisMonth += item.price
                }
                tallyReflection(for: item, worthIt: &worthItCount, regretted: &regrettedCount, pending: &pendingReflectionCount)
            case .boughtEarly:
                resolvedCount += 1
                totalEarlySpent += item.price
                if isThisMonth {
                    spentThisMonth += item.price
                }
                tallyReflection(for: item, worthIt: &worthItCount, regretted: &regrettedCount, pending: &pendingReflectionCount)
            }
        }

        let averagePrice: Decimal = items.isEmpty ? 0 : (totalAllPrices / Decimal(items.count))
        let skipRate = resolvedCount > 0
            ? Int((Double(skippedCount) / Double(resolvedCount) * 100.0).rounded())
            : 0
        let reclaimedHours = preferences.workHours(for: totalSaved)
        let compoundedSaved = preferences.compoundedFutureValue(for: totalSaved)
        let (currentStreak, longestStreak) = computeStreaks(items: items)

        let totalReflected = worthItCount + regrettedCount
        let worthItScore: Int? = totalReflected > 0
            ? Int((Double(worthItCount) / Double(totalReflected) * 100.0).rounded())
            : nil

        let capRemaining: Decimal?
        let capFraction: Double?
        let overCap: Bool
        if preferences.monthlyDiscretionaryCap > 0 {
            let capDecimal = Decimal(preferences.monthlyDiscretionaryCap)
            let spentDouble = NSDecimalNumber(decimal: spentThisMonth).doubleValue
            capRemaining = max(Decimal.zero, capDecimal - spentThisMonth)
            capFraction = min(1.0, max(0.0, spentDouble / preferences.monthlyDiscretionaryCap))
            overCap = spentThisMonth > capDecimal
        } else {
            capRemaining = nil
            capFraction = nil
            overCap = false
        }

        let monthlyPoints = buildMonthlyPoints(items: items, now: now, calendar: calendar)
        let triggerBreakdowns = buildTriggerBreakdowns(items: items)
        let categoryBreakdowns = buildCategoryBreakdowns(items: items)
        let bucketAllocations = preferences.allocateAcrossBuckets(totalSaved: totalSaved)

        return InsightsSummary(
            totalSaved: totalSaved,
            compoundedTotalSaved: compoundedSaved,
            savedThisMonth: savedThisMonth,
            spentThisMonth: spentThisMonth,
            monthlyCapRemaining: capRemaining,
            monthlyCapProgressFraction: capFraction,
            isOverMonthlyCap: overCap,
            totalMindfulSpent: totalMindfulSpent,
            totalEarlySpent: totalEarlySpent,
            averageUrgePrice: averagePrice,
            workHoursReclaimed: reclaimedHours,
            skipRatePercent: skipRate,
            skippedCount: skippedCount,
            resolvedCount: resolvedCount,
            coolingCount: coolingCount,
            readyToDecideCount: readyCount,
            currentSkipStreak: currentStreak,
            longestSkipStreak: longestStreak,
            worthItCount: worthItCount,
            regrettedCount: regrettedCount,
            pendingReflectionCount: pendingReflectionCount,
            worthItScorePercent: worthItScore,
            goalProgressFraction: preferences.goalProgressFraction(totalSaved: totalSaved),
            goalProgressPercent: preferences.goalProgressPercent(totalSaved: totalSaved),
            bucketAllocations: bucketAllocations,
            monthlyPoints: monthlyPoints,
            triggerBreakdowns: triggerBreakdowns,
            categoryBreakdowns: categoryBreakdowns
        )
    }

    private static func tallyReflection(
        for item: ImpulseItem,
        worthIt: inout Int,
        regretted: inout Int,
        pending: inout Int
    ) {
        switch item.purchaseReflection {
        case .worthIt:
            worthIt += 1
        case .regretted:
            regretted += 1
        case nil:
            pending += 1
        }
    }

    private static func computeStreaks(items: [ImpulseItem]) -> (current: Int, longest: Int) {
        let resolvedChronological = items
            .filter { $0.status.isResolved }
            .sorted { ($0.resolvedAt ?? $0.createdAt) < ($1.resolvedAt ?? $1.createdAt) }

        var longest = 0
        var running = 0
        for item in resolvedChronological {
            if item.status == .skipped {
                running += 1
                longest = max(longest, running)
            } else {
                running = 0
            }
        }
        return (current: running, longest: longest)
    }

    private static func buildMonthlyPoints(
        items: [ImpulseItem],
        now: Date,
        calendar: Calendar
    ) -> [MonthlyOutcomePoint] {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.dateFormat = "MMM"

        guard let thisMonthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: now)) else {
            return []
        }

        var points: [MonthlyOutcomePoint] = []
        for offset in stride(from: -5, through: 0, by: 1) {
            guard let monthStart = calendar.date(byAdding: .month, value: offset, to: thisMonthStart),
                  let nextMonthStart = calendar.date(byAdding: .month, value: 1, to: monthStart) else {
                continue
            }

            var savedSum = 0.0
            var boughtSum = 0.0

            for item in items where item.status.isResolved {
                let eventDate = item.resolvedAt ?? item.createdAt
                guard eventDate >= monthStart && eventDate < nextMonthStart else { continue }
                if item.status == .skipped {
                    savedSum += item.priceDouble
                } else {
                    boughtSum += item.priceDouble
                }
            }

            let label = formatter.string(from: monthStart)
            points.append(MonthlyOutcomePoint(monthStart: monthStart, monthLabel: label, series: .saved, amount: savedSum))
            points.append(MonthlyOutcomePoint(monthStart: monthStart, monthLabel: label, series: .bought, amount: boughtSum))
        }

        return points
    }

    private static func buildTriggerBreakdowns(items: [ImpulseItem]) -> [TriggerBreakdown] {
        ImpulseTrigger.allCases.compactMap { trigger in
            let matching = items.filter { $0.trigger == trigger }
            guard !matching.isEmpty else { return nil }

            let skipped = matching.filter { $0.status == .skipped }
            let resolved = matching.filter { $0.status.isResolved }
            let savedAmount = skipped.reduce(Decimal.zero) { $0 + $1.price }
            let urgeAmount = matching.reduce(Decimal.zero) { $0 + $1.price }

            return TriggerBreakdown(
                trigger: trigger,
                totalCount: matching.count,
                skippedCount: skipped.count,
                resolvedCount: resolved.count,
                savedAmount: savedAmount,
                totalUrgeAmount: urgeAmount
            )
        }
        .sorted { $0.totalUrgeAmount > $1.totalUrgeAmount }
    }

    private static func buildCategoryBreakdowns(items: [ImpulseItem]) -> [CategoryBreakdown] {
        ItemCategory.allCases.compactMap { category in
            let matching = items.filter { $0.category == category }
            guard !matching.isEmpty else { return nil }

            let skipped = matching.filter { $0.status == .skipped }
            let resolved = matching.filter { $0.status.isResolved }
            let savedAmount = skipped.reduce(Decimal.zero) { $0 + $1.price }
            let urgeAmount = matching.reduce(Decimal.zero) { $0 + $1.price }

            return CategoryBreakdown(
                category: category,
                totalCount: matching.count,
                skippedCount: skipped.count,
                resolvedCount: resolved.count,
                savedAmount: savedAmount,
                totalUrgeAmount: urgeAmount
            )
        }
        .sorted { $0.savedAmount == $1.savedAmount ? $0.totalUrgeAmount > $1.totalUrgeAmount : $0.savedAmount > $1.savedAmount }
    }
}
