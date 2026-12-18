import Foundation

struct PausePreferences: Codable, Equatable, Sendable {
    var hourlyRate: Double
    var currencyCode: String
    var defaultDurationHours: Int
    var useSmartTiers: Bool
    var notificationsEnabled: Bool
    var hideAmountsOnLaunch: Bool
    var savingsGoalTitle: String
    var savingsGoalAmount: Double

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
        savingsGoalAmount: 1000.0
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
        static let hasCompletedOnboarding = "impulsePause.hasCompletedOnboarding"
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

        return PausePreferences(
            hourlyRate: max(1.0, rate),
            currencyCode: currency,
            defaultDurationHours: max(1, defaultHours),
            useSmartTiers: smartTiers,
            notificationsEnabled: notifications,
            hideAmountsOnLaunch: hideAmounts,
            savingsGoalTitle: goalTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? standard.savingsGoalTitle : goalTitle,
            savingsGoalAmount: max(0.0, goalAmount)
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
        let safeRate = max(1.0, hourlyRate)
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
}
