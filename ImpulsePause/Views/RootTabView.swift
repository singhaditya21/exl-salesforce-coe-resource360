import SwiftData
import SwiftUI

struct RootTabView: View {
    @Query(sort: \ImpulseItem.createdAt, order: .reverse) private var items: [ImpulseItem]

    @AppStorage(PausePreferences.StorageKey.hourlyRate) private var hourlyRate: Double = 40.0
    @AppStorage(PausePreferences.StorageKey.currencyCode) private var currencyCode: String = PausePreferences.defaultCurrencyCode
    @AppStorage(PausePreferences.StorageKey.defaultDurationHours) private var defaultDurationHours: Int = 72
    @AppStorage(PausePreferences.StorageKey.useSmartTiers) private var useSmartTiers: Bool = true
    @AppStorage(PausePreferences.StorageKey.notificationsEnabled) private var notificationsEnabled: Bool = true
    @AppStorage(PausePreferences.StorageKey.hideAmountsOnLaunch) private var hideAmountsOnLaunch: Bool = false
    @AppStorage(PausePreferences.StorageKey.savingsGoalTitle) private var savingsGoalTitle: String = "Freedom Buffer"
    @AppStorage(PausePreferences.StorageKey.savingsGoalAmount) private var savingsGoalAmount: Double = 1000.0
    @AppStorage(PausePreferences.StorageKey.hasCompletedOnboarding) private var hasCompletedOnboarding: Bool = false

    @State private var selectedTab: Int = 0
    @State private var isAmountsRedacted: Bool = false
    @State private var didApplyLaunchRedaction: Bool = false
    @State private var showingOnboarding: Bool = false
    @State private var deepLinkNewPauseTrigger: Bool = false

    private var preferences: PausePreferences {
        PausePreferences(
            hourlyRate: max(1.0, hourlyRate),
            currencyCode: currencyCode,
            defaultDurationHours: max(1, defaultDurationHours),
            useSmartTiers: useSmartTiers,
            notificationsEnabled: notificationsEnabled,
            hideAmountsOnLaunch: hideAmountsOnLaunch,
            savingsGoalTitle: savingsGoalTitle.isEmpty ? "Freedom Buffer" : savingsGoalTitle,
            savingsGoalAmount: max(0.0, savingsGoalAmount)
        )
    }

    private var readyCount: Int {
        let now = Date.now
        return items.filter { $0.isReadyToDecide(at: now) }.count
    }

    private var syncSignature: String {
        let itemPart = items.map { "\($0.id.uuidString):\($0.statusRaw):\($0.priceCents):\($0.targetUnlockAt.timeIntervalSince1970)" }.joined(separator: "|")
        return "\(itemPart)#\(currencyCode)#\(hourlyRate)#\(savingsGoalTitle)#\(savingsGoalAmount)"
    }

    var body: some View {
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
            WidgetSnapshotStore.sync(items: items, preferences: preferences)
        }
        .onChange(of: hasCompletedOnboarding) { _, completed in
            showingOnboarding = !completed
        }
        .onChange(of: syncSignature) { _, _ in
            WidgetSnapshotStore.sync(items: items, preferences: preferences)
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
        .sheet(isPresented: $showingOnboarding) {
            OnboardingSheet()
        }
    }
}

#Preview {
    RootTabView()
        .modelContainer(PreviewSampleContainer.make())
}
