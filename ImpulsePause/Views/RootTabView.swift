import SwiftData
import SwiftUI

struct RootTabView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: \ImpulseItem.createdAt, order: .reverse) private var items: [ImpulseItem]

    @AppStorage(PausePreferences.StorageKey.hourlyRate) private var hourlyRate: Double = 40.0
    @AppStorage(PausePreferences.StorageKey.currencyCode) private var currencyCode: String = PausePreferences.defaultCurrencyCode
    @AppStorage(PausePreferences.StorageKey.defaultDurationHours) private var defaultDurationHours: Int = 72
    @AppStorage(PausePreferences.StorageKey.useSmartTiers) private var useSmartTiers: Bool = true
    @AppStorage(PausePreferences.StorageKey.notificationsEnabled) private var notificationsEnabled: Bool = true
    @AppStorage(PausePreferences.StorageKey.hideAmountsOnLaunch) private var hideAmountsOnLaunch: Bool = false
    @AppStorage(PausePreferences.StorageKey.savingsGoalTitle) private var savingsGoalTitle: String = "Freedom Buffer"
    @AppStorage(PausePreferences.StorageKey.savingsGoalAmount) private var savingsGoalAmount: Double = 1000.0
    @AppStorage(PausePreferences.StorageKey.annualReturnRatePercent) private var annualReturnRatePercent: Double = 8.0
    @AppStorage(PausePreferences.StorageKey.compoundingYears) private var compoundingYears: Int = 10
    @AppStorage(PausePreferences.StorageKey.monthlyDiscretionaryCap) private var monthlyDiscretionaryCap: Double = 400.0
    @AppStorage(PausePreferences.StorageKey.requirePreBuyRealityCheck) private var requirePreBuyRealityCheck: Bool = true
    @AppStorage(PausePreferences.StorageKey.requireBiometricLock) private var requireBiometricLock: Bool = false
    @AppStorage(PausePreferences.StorageKey.goalBucketsJSON) private var goalBucketsJSON: String = ""
    @AppStorage(PausePreferences.StorageKey.hasCompletedOnboarding) private var hasCompletedOnboarding: Bool = false

    @State private var selectedTab: Int = 0
    @State private var isAmountsRedacted: Bool = false
    @State private var didApplyLaunchRedaction: Bool = false
    @State private var showingOnboarding: Bool = false
    @State private var deepLinkNewPauseTrigger: Bool = false

    private var preferences: PausePreferences {
        let buckets = goalBucketsJSON.isEmpty
            ? GoalBucket.defaultBuckets
            : PausePreferences.decodeBuckets(goalBucketsJSON, fallbackTitle: savingsGoalTitle, fallbackAmount: savingsGoalAmount)

        return PausePreferences(
            hourlyRate: max(1.0, hourlyRate),
            currencyCode: currencyCode,
            defaultDurationHours: max(1, defaultDurationHours),
            useSmartTiers: useSmartTiers,
            notificationsEnabled: notificationsEnabled,
            hideAmountsOnLaunch: hideAmountsOnLaunch,
            savingsGoalTitle: savingsGoalTitle.isEmpty ? "Freedom Buffer" : savingsGoalTitle,
            savingsGoalAmount: max(0.0, savingsGoalAmount),
            annualReturnRatePercent: min(25.0, max(1.0, annualReturnRatePercent)),
            compoundingYears: min(40, max(1, compoundingYears)),
            monthlyDiscretionaryCap: max(0.0, monthlyDiscretionaryCap),
            requirePreBuyRealityCheck: requirePreBuyRealityCheck,
            requireBiometricLock: requireBiometricLock,
            goalBuckets: buckets
        )
    }

    private var readyCount: Int {
        let now = Date.now
        return items.filter { $0.isReadyToDecide(at: now) }.count
    }

    private var syncSignature: String {
        let itemPart = items.map { "\($0.id.uuidString):\($0.statusRaw):\($0.priceCents):\($0.targetUnlockAt.timeIntervalSince1970):\($0.purchaseReflectionRaw ?? "")" }.joined(separator: "|")
        return "\(itemPart)#\(currencyCode)#\(hourlyRate)#\(savingsGoalTitle)#\(savingsGoalAmount)#\(goalBucketsJSON)"
    }

    var body: some View {
        AppLockGateView(isLockEnabled: requireBiometricLock) {
            TabView(selection: $selectedTab) {
                VaultView(
                    preferences: preferences,
                    isRedacted: $isAmountsRedacted,
                    externalNewPauseTrigger: $deepLinkNewPauseTrigger
                )
                .tabItem {
                    Label("Vault", systemImage: "hourglass")
                }
                .tag(0)
                .badge(readyCount)

                InsightsView(
                    preferences: preferences,
                    isRedacted: $isAmountsRedacted
                )
                .tabItem {
                    Label("Insights", systemImage: "chart.bar.xaxis")
                }
                .tag(1)

                HistoryView(
                    preferences: preferences,
                    isRedacted: $isAmountsRedacted
                )
                .tabItem {
                    Label("History", systemImage: "clock.arrow.circlepath")
                }
                .tag(2)
            }
            .sheet(isPresented: $showingOnboarding) {
                OnboardingSheet()
            }
        }
        .onAppear {
            if !didApplyLaunchRedaction {
                isAmountsRedacted = hideAmountsOnLaunch
                didApplyLaunchRedaction = true

                let args = ProcessInfo.processInfo.arguments
                if args.contains("--tab-insights") {
                    selectedTab = 1
                } else if args.contains("--tab-history") {
                    selectedTab = 2
                }
                if args.contains("--open-new-pause") {
                    selectedTab = 0
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        deepLinkNewPauseTrigger = true
                    }
                }
            }
            if !hasCompletedOnboarding {
                Task { @MainActor in
                    showingOnboarding = true
                }
            }
            Task {
                await SharedInboxStore.drainIntoSwiftData(context: modelContext, preferences: preferences)
            }
            WidgetSnapshotStore.sync(items: items, preferences: preferences)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task {
                    await SharedInboxStore.drainIntoSwiftData(context: modelContext, preferences: preferences)
                }
            }
        }
        .onChange(of: hasCompletedOnboarding) { _, completed in
            showingOnboarding = !completed
        }
        .onChange(of: syncSignature) { _, _ in
            WidgetSnapshotStore.sync(items: items, preferences: preferences)
        }
        .onReceive(NotificationCenter.default.publisher(for: .openNewPauseFromShortcut)) { _ in
            selectedTab = 0
            deepLinkNewPauseTrigger = true
        }
        .onOpenURL { url in
            guard url.scheme == "impulsepause" else { return }
            switch url.host {
            case "new":
                selectedTab = 0
                deepLinkNewPauseTrigger = true
            case "insights":
                selectedTab = 1
            case "history":
                selectedTab = 2
            default:
                selectedTab = 0
            }
        }
    }
}

#Preview {
    RootTabView()
        .modelContainer(PreviewSampleContainer.make())
}
