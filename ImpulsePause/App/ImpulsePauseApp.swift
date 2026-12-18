import SwiftData
import SwiftUI

@main
struct ImpulsePauseApp: App {
    let container: ModelContainer

    init() {
        let args = ProcessInfo.processInfo.arguments
        let isUITesting = args.contains("--uitesting")
        let shouldSkipOnboarding = args.contains("--skip-onboarding")
        let shouldResetOnboarding = args.contains("--show-onboarding")
        let shouldSeedSamples = args.contains("--seed-sample-data")

        if isUITesting {
            let defaults = UserDefaults.standard
            defaults.removeObject(forKey: PausePreferences.StorageKey.hourlyRate)
            defaults.removeObject(forKey: PausePreferences.StorageKey.currencyCode)
            defaults.removeObject(forKey: PausePreferences.StorageKey.defaultDurationHours)
            defaults.removeObject(forKey: PausePreferences.StorageKey.useSmartTiers)
            defaults.removeObject(forKey: PausePreferences.StorageKey.notificationsEnabled)
            defaults.removeObject(forKey: PausePreferences.StorageKey.hideAmountsOnLaunch)
            defaults.removeObject(forKey: PausePreferences.StorageKey.savingsGoalTitle)
            defaults.removeObject(forKey: PausePreferences.StorageKey.savingsGoalAmount)
            defaults.removeObject(forKey: PausePreferences.StorageKey.annualReturnRatePercent)
            defaults.removeObject(forKey: PausePreferences.StorageKey.compoundingYears)
            defaults.removeObject(forKey: PausePreferences.StorageKey.monthlyDiscretionaryCap)
            defaults.removeObject(forKey: PausePreferences.StorageKey.requirePreBuyRealityCheck)
            defaults.removeObject(forKey: PausePreferences.StorageKey.requireBiometricLock)
            defaults.removeObject(forKey: PausePreferences.StorageKey.goalBucketsJSON)
        }

        if shouldSkipOnboarding {
            UserDefaults.standard.set(true, forKey: PausePreferences.StorageKey.hasCompletedOnboarding)
        } else if shouldResetOnboarding {
            UserDefaults.standard.set(false, forKey: PausePreferences.StorageKey.hasCompletedOnboarding)
        }

        do {
            if isUITesting {
                let config = ModelConfiguration(isStoredInMemoryOnly: true)
                container = try ModelContainer(for: ImpulseItem.self, configurations: config)
            } else {
                container = try ModelContainer(for: ImpulseItem.self)
            }

            if shouldSeedSamples {
                let context = container.mainContext
                let existingCount = (try? context.fetchCount(FetchDescriptor<ImpulseItem>())) ?? 0
                if existingCount == 0 {
                    for sample in ImpulseItem.sampleItems() {
                        context.insert(sample)
                    }
                    try? context.save()
                }
            }
        } catch {
            fatalError("Failed to initialize SwiftData ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
        }
        .modelContainer(container)
    }
}

@MainActor
enum PreviewSampleContainer {
    static func make() -> ModelContainer {
        let config = ModelConfiguration(isStoredInMemoryOnly: true)
        let container = try! ModelContainer(for: ImpulseItem.self, configurations: config)
        for item in ImpulseItem.sampleItems() {
            container.mainContext.insert(item)
        }
        return container
    }
}
