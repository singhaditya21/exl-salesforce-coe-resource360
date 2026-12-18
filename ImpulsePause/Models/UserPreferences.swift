import Foundation

struct GoalBucketAllocation: Equatable, Identifiable, Sendable {
    var id: UUID { bucket.id }
    let bucket: GoalBucket
    let fundedAmount: Double
    let progressFraction: Double
    let isCompleted: Bool
}

struct PausePreferences: Codable, Equatable, Sendable {
    var hourlyRate: Double
    var currencyCode: String
    var defaultDurationHours: Int
    var useSmartTiers: Bool
    var notificationsEnabled: Bool
    var hideAmountsOnLaunch: Bool
    var savingsGoalTitle: String
    var savingsGoalAmount: Double
    var annualReturnRatePercent: Double
    var compoundingYears: Int
    var monthlyDiscretionaryCap: Double
    var requirePreBuyRealityCheck: Bool
    var requireBiometricLock: Bool
    var goalBuckets: [GoalBucket]

    static var defaultCurrencyCode: String {
        Locale.current.currency?.identifier ?? "USD"
    }

    static let standard = PausePreferences(
        hourlyRate: 40.0,
        currencyCode: defaultCurrencyCode,
        defaultDurationHours: DurationPreset.hours72.hours,
        useSmartTiers: true,
        notificationsEnabled: true,
        hideAmountsOnLaunch: false,
        savingsGoalTitle: "Freedom Buffer",
        savingsGoalAmount: 1000.0,
        annualReturnRatePercent: 8.0,
        compoundingYears: 10,
        monthlyDiscretionaryCap: 400.0,
        requirePreBuyRealityCheck: true,
        requireBiometricLock: false,
        goalBuckets: GoalBucket.defaultBuckets
    )

    static let supportedCurrencies: [String] = [
        "USD", "EUR", "GBP", "INR", "CAD", "AUD", "JPY", "SGD"
    ]

    enum StorageKey {
        static let hourlyRate = "impulsePause.hourlyRate"
        static let currencyCode = "impulsePause.currencyCode"
        static let defaultDurationHours = "impulsePause.defaultDurationHours"
        static let useSmartTiers = "impulsePause.useSmartTiers"
        static let notificationsEnabled = "impulsePause.notificationsEnabled"
        static let hideAmountsOnLaunch = "impulsePause.hideAmountsOnLaunch"
        static let savingsGoalTitle = "impulsePause.savingsGoalTitle"
        static let savingsGoalAmount = "impulsePause.savingsGoalAmount"
        static let annualReturnRatePercent = "impulsePause.annualReturnRatePercent"
        static let compoundingYears = "impulsePause.compoundingYears"
        static let monthlyDiscretionaryCap = "impulsePause.monthlyDiscretionaryCap"
        static let requirePreBuyRealityCheck = "impulsePause.requirePreBuyRealityCheck"
        static let requireBiometricLock = "impulsePause.requireBiometricLock"
        static let goalBucketsJSON = "impulsePause.goalBucketsJSON"
        static let hasCompletedOnboarding = "impulsePause.hasCompletedOnboarding"
    }

    static func encodeBuckets(_ buckets: [GoalBucket]) -> String {
        guard let data = try? JSONEncoder().encode(buckets),
              let json = String(data: data, encoding: .utf8) else {
            return "[]"
        }
        return json
    }

    static func decodeBuckets(_ json: String, fallbackTitle: String = "Freedom Buffer", fallbackAmount: Double = 1000.0) -> [GoalBucket] {
        if let data = json.data(using: .utf8),
           let decoded = try? JSONDecoder().decode([GoalBucket].self, from: data),
           !decoded.isEmpty {
            return decoded
        }
        if fallbackAmount > 0 {
            return [GoalBucket(title: fallbackTitle.isEmpty ? "Freedom Buffer" : fallbackTitle, targetAmount: fallbackAmount)]
        }
        return GoalBucket.defaultBuckets
    }

    static func load(from defaults: UserDefaults = .standard) -> PausePreferences {
        let rate = defaults.object(forKey: StorageKey.hourlyRate) as? Double ?? standard.hourlyRate
        let currency = defaults.string(forKey: StorageKey.currencyCode) ?? standard.currencyCode
        let defaultHours = defaults.object(forKey: StorageKey.defaultDurationHours) as? Int ?? standard.defaultDurationHours
        let smartTiers = defaults.object(forKey: StorageKey.useSmartTiers) as? Bool ?? standard.useSmartTiers
        let notifications = defaults.object(forKey: StorageKey.notificationsEnabled) as? Bool ?? standard.notificationsEnabled
        let hideAmounts = defaults.object(forKey: StorageKey.hideAmountsOnLaunch) as? Bool ?? standard.hideAmountsOnLaunch
        let goalTitle = defaults.string(forKey: StorageKey.savingsGoalTitle) ?? standard.savingsGoalTitle
        let goalAmount = defaults.object(forKey: StorageKey.savingsGoalAmount) as? Double ?? standard.savingsGoalAmount
        let returnRate = defaults.object(forKey: StorageKey.annualReturnRatePercent) as? Double ?? standard.annualReturnRatePercent
        let years = defaults.object(forKey: StorageKey.compoundingYears) as? Int ?? standard.compoundingYears
        let monthlyCap = defaults.object(forKey: StorageKey.monthlyDiscretionaryCap) as? Double ?? standard.monthlyDiscretionaryCap
        let preBuyCheck = defaults.object(forKey: StorageKey.requirePreBuyRealityCheck) as? Bool ?? standard.requirePreBuyRealityCheck
        let biometricLock = defaults.object(forKey: StorageKey.requireBiometricLock) as? Bool ?? standard.requireBiometricLock
        let bucketsJSON = defaults.string(forKey: StorageKey.goalBucketsJSON) ?? ""
        let buckets = bucketsJSON.isEmpty
            ? standard.goalBuckets
            : decodeBuckets(bucketsJSON, fallbackTitle: goalTitle, fallbackAmount: goalAmount)

        return PausePreferences(
            hourlyRate: max(1.0, rate),
            currencyCode: currency,
            defaultDurationHours: max(1, defaultHours),
            useSmartTiers: smartTiers,
            notificationsEnabled: notifications,
            hideAmountsOnLaunch: hideAmounts,
            savingsGoalTitle: goalTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? standard.savingsGoalTitle : goalTitle,
            savingsGoalAmount: max(0.0, goalAmount),
            annualReturnRatePercent: min(25.0, max(1.0, returnRate)),
            compoundingYears: min(40, max(1, years)),
            monthlyDiscretionaryCap: max(0.0, monthlyCap),
            requirePreBuyRealityCheck: preBuyCheck,
            requireBiometricLock: biometricLock,
            goalBuckets: buckets
        )
    }

    func save(to defaults: UserDefaults = .standard) {
        defaults.set(max(1.0, hourlyRate), forKey: StorageKey.hourlyRate)
        defaults.set(currencyCode, forKey: StorageKey.currencyCode)
        defaults.set(max(1, defaultDurationHours), forKey: StorageKey.defaultDurationHours)
        defaults.set(useSmartTiers, forKey: StorageKey.useSmartTiers)
        defaults.set(notificationsEnabled, forKey: StorageKey.notificationsEnabled)
        defaults.set(hideAmountsOnLaunch, forKey: StorageKey.hideAmountsOnLaunch)
        defaults.set(savingsGoalTitle, forKey: StorageKey.savingsGoalTitle)
        defaults.set(max(0.0, savingsGoalAmount), forKey: StorageKey.savingsGoalAmount)
        defaults.set(annualReturnRatePercent, forKey: StorageKey.annualReturnRatePercent)
        defaults.set(compoundingYears, forKey: StorageKey.compoundingYears)
        defaults.set(max(0.0, monthlyDiscretionaryCap), forKey: StorageKey.monthlyDiscretionaryCap)
        defaults.set(requirePreBuyRealityCheck, forKey: StorageKey.requirePreBuyRealityCheck)
        defaults.set(requireBiometricLock, forKey: StorageKey.requireBiometricLock)
        defaults.set(Self.encodeBuckets(goalBuckets), forKey: StorageKey.goalBucketsJSON)
    }

    static func hourlyRateFromMonthlyTakeHome(_ monthlyTakeHome: Double, hoursPerWeek: Double = 40.0) -> Double {
        let monthlyHours = max(1.0, hoursPerWeek * 4.333)
        return max(1.0, (monthlyTakeHome / monthlyHours).rounded())
    }

    static func hourlyRateFromAnnualTakeHome(_ annualTakeHome: Double, hoursPerWeek: Double = 40.0, weeksPerYear: Double = 50.0) -> Double {
        let annualHours = max(1.0, hoursPerWeek * weeksPerYear)
        return max(1.0, (annualTakeHome / annualHours).rounded())
    }

    func workHours(for price: Decimal) -> Double {
        let amount = NSDecimalNumber(decimal: price).doubleValue
        guard amount.isFinite, amount > 0 else { return 0.0 }
        let safeRate = (hourlyRate.isFinite && hourlyRate >= 1.0) ? hourlyRate : 1.0
        return max(0.0, amount / safeRate)
    }

    func formattedWorkHours(for price: Decimal) -> String {
        let hours = workHours(for: price)
        if hours <= 0 {
            return "0m of work"
        } else if hours < 1.0 {
            let minutes = max(1, Int((hours * 60.0).rounded()))
            return "\(minutes)m of work"
        } else {
            return String(format: "%.1f hrs of work", hours)
        }
    }

    /// Compounded future value: P * (1 + r)^n
    func compoundedFutureValue(for amount: Decimal) -> Decimal {
        let principal = NSDecimalNumber(decimal: amount).doubleValue
        guard principal.isFinite, principal > 0 else { return 0 }
        let clampedRatePct = annualReturnRatePercent.isFinite ? min(50.0, max(0.0, annualReturnRatePercent)) : 0.0
        let rate = clampedRatePct / 100.0
        let years = Double(min(50, max(1, compoundingYears)))
        let future = principal * pow(1.0 + rate, years)
        guard future.isFinite else { return amount }
        return Decimal(future.rounded())
    }

    func suggestedDurationHours(for price: Decimal) -> Int {
        guard useSmartTiers else {
            return defaultDurationHours
        }
        let amount = NSDecimalNumber(decimal: price).doubleValue
        if amount < 50.0 {
            return DurationPreset.hours24.hours
        } else if amount <= 200.0 {
            return DurationPreset.hours72.hours
        } else if amount <= 500.0 {
            return DurationPreset.days7.hours
        } else {
            return DurationPreset.days30.hours
        }
    }

    func goalProgressFraction(totalSaved: Decimal) -> Double? {
        guard savingsGoalAmount > 0 else { return nil }
        let savedDouble = NSDecimalNumber(decimal: totalSaved).doubleValue
        return min(1.0, max(0.0, savedDouble / savingsGoalAmount))
    }

    func goalProgressPercent(totalSaved: Decimal) -> Int? {
        guard savingsGoalAmount > 0 else { return nil }
        let savedDouble = NSDecimalNumber(decimal: totalSaved).doubleValue
        return max(0, Int(((savedDouble / savingsGoalAmount) * 100.0).rounded()))
    }

    /// Waterfall allocation across multiple Goal Buckets in priority order
    func allocateAcrossBuckets(totalSaved: Decimal) -> [GoalBucketAllocation] {
        var remaining = max(0.0, NSDecimalNumber(decimal: totalSaved).doubleValue)
        return goalBuckets.map { bucket in
            let target = max(1.0, bucket.targetAmount)
            let funded = min(target, remaining)
            remaining = max(0.0, remaining - funded)
            let fraction = min(1.0, funded / target)
            return GoalBucketAllocation(
                bucket: bucket,
                fundedAmount: funded,
                progressFraction: fraction,
                isCompleted: funded >= target
            )
        }
    }
}
