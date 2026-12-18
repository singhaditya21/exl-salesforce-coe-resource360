import StoreKit
import SwiftData
import SwiftUI

struct VaultView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.requestReview) private var requestReview
    @Query(sort: \ImpulseItem.targetUnlockAt, order: .forward) private var allItems: [ImpulseItem]

    let preferences: PausePreferences
    @Binding var isRedacted: Bool
    @Binding var externalNewPauseTrigger: Bool

    enum VaultSortOrder: String, CaseIterable, Identifiable {
        case soonest = "Unlocking Soonest"
        case highestPrice = "Highest Price"
        case newest = "Recently Added"

        var id: String { rawValue }
    }

    @State private var sortOrder: VaultSortOrder = .soonest
    @State private var showingNewPause = false
    @State private var showingWalkAway = false
    @State private var selectedItem: ImpulseItem?
    @State private var realityCheckItem: ImpulseItem?
    @State private var bankedHapticTrigger = 0

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 1.0)) { context in
                let now = context.date
                let summary = InsightsCalculator.summarize(items: allItems, preferences: preferences, now: now)
                let activeItems = sortItems(allItems.filter { $0.isActiveInVault })
                let readyItems = activeItems.filter { $0.isReadyToDecide(at: now) }
                let coolingItems = activeItems.filter { !$0.isReadyToDecide(at: now) }

                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        summaryBanner(summary: summary)

                        if activeItems.isEmpty {
                            emptyVaultCard
                        } else {
                            if !readyItems.isEmpty {
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack {
                                        Label("Ready to Decide", systemImage: "bell.badge.fill")
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.orange)
                                        Spacer()
                                        Text("\(readyItems.count)")
                                            .font(.caption.monospacedDigit().weight(.bold))
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 3)
                                            .background(Color.orange.opacity(0.16), in: Capsule())
                                            .foregroundStyle(.orange)
                                    }

                                    ForEach(readyItems) { item in
                                        Button {
                                            selectedItem = item
                                        } label: {
                                            ImpulseCardView(
                                                item: item,
                                                now: now,
                                                preferences: preferences,
                                                isRedacted: isRedacted,
                                                onSkip: { skipItem(item, at: now) },
                                                onSnooze48h: { snoozeItem(item, hours: 48, at: now) },
                                                onBought: { initiateBuyFlow(for: item, at: now) }
                                            )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }

                            if !coolingItems.isEmpty {
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack {
                                        Label("Cooling Off", systemImage: "hourglass")
                                            .font(.subheadline.weight(.semibold))
                                            .foregroundStyle(.secondary)
                                        Spacer()
                                        Text("\(coolingItems.count)")
                                            .font(.caption.monospacedDigit().weight(.semibold))
                                            .foregroundStyle(.secondary)
                                    }

                                    ForEach(coolingItems) { item in
                                        Button {
                                            selectedItem = item
                                        } label: {
                                            ImpulseCardView(
                                                item: item,
                                                now: now,
                                                preferences: preferences,
                                                isRedacted: isRedacted,
                                                onSkip: { skipItem(item, at: now) },
                                                onSnooze48h: { snoozeItem(item, hours: 48, at: now) },
                                                onBought: { initiateBuyFlow(for: item, at: now) }
                                            )
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
                .background(Color(.systemGroupedBackground))
            }
            .navigationTitle("Pause Vault")
            .toolbar {
                ToolbarItemGroup(placement: .topBarLeading) {
                    Button {
                        isRedacted.toggle()
                    } label: {
                        Image(systemName: isRedacted ? "eye.slash.fill" : "eye")
                    }
                    .accessibilityLabel(isRedacted ? "Show amounts" : "Hide amounts")

                    Menu {
                        Picker("Sort Active Pauses", selection: $sortOrder) {
                            ForEach(VaultSortOrder.allCases) { option in
                                Text(option.rawValue).tag(option)
                            }
                        }
                    } label: {
                        Image(systemName: "arrow.up.arrow.down.circle")
                    }
                    .accessibilityLabel("Sort active pauses")
                }

                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        showingWalkAway = true
                    } label: {
                        Image(systemName: "figure.walk.circle")
                    }
                    .accessibilityLabel("30-Minute Store Walk-Away")
                    .accessibilityIdentifier("walkAwayToolbarButton")

                    Button {
                        showingNewPause = true
                    } label: {
                        Label("Pause Item", systemImage: "plus.circle.fill")
                            .font(.subheadline.weight(.semibold))
                    }
                    .accessibilityIdentifier("addPauseToolbarButton")
                }
            }
            .onChange(of: externalNewPauseTrigger) { _, shouldOpen in
                if shouldOpen {
                    showingNewPause = true
                    externalNewPauseTrigger = false
                }
            }
            .sheet(isPresented: $showingNewPause) {
                NewPauseSheet(preferences: preferences)
            }
            .sheet(isPresented: $showingWalkAway) {
                WalkAwayQuickSheet(preferences: preferences)
            }
            .sheet(item: $selectedItem) { item in
                ItemDetailSheet(
                    item: item,
                    preferences: preferences,
                    isRedacted: isRedacted,
                    onBankedSavings: { bankedHapticTrigger += 1 }
                )
            }
            .sheet(item: $realityCheckItem) { item in
                RealityCheckSheet(
                    item: item,
                    preferences: preferences,
                    onSkipAndSave: { skipItem(item, at: .now) },
                    onConfirmBought: { buyItem(item, at: .now) }
                )
            }
            .sensoryFeedback(.success, trigger: bankedHapticTrigger)
        }
    }

    private func sortItems(_ list: [ImpulseItem]) -> [ImpulseItem] {
        switch sortOrder {
        case .soonest:
            return list.sorted { $0.targetUnlockAt < $1.targetUnlockAt }
        case .highestPrice:
            return list.sorted { $0.priceCents > $1.priceCents }
        case .newest:
            return list.sorted { $0.createdAt > $1.createdAt }
        }
    }

    private func summaryBanner(summary: InsightsSummary) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Saved This Month")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)

                    Text(PauseFormatters.currency(summary.savedThisMonth, currencyCode: preferences.currencyCode, redacted: isRedacted))
                        .font(.title2.bold().monospacedDigit())
                        .foregroundStyle(.teal)

                    Text("\(PauseFormatters.hoursSummary(preferences.workHours(for: summary.savedThisMonth), redacted: isRedacted)) reclaimed · \(preferences.compoundingYears)yr: \(PauseFormatters.currency(preferences.compoundedFutureValue(for: summary.savedThisMonth), currencyCode: preferences.currencyCode, redacted: isRedacted))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 6) {
                    if SupporterStore.shared.hasLifetimeSupporterBadge {
                        statPill(title: "Supporter", value: "★ Indie")
                    }
                    statPill(title: "Lifetime", value: PauseFormatters.currency(summary.totalSaved, currencyCode: preferences.currencyCode, redacted: isRedacted))
                    if summary.currentSkipStreak > 0 {
                        statPill(title: "Streak", value: "\(summary.currentSkipStreak) skipped")
                    } else {
                        statPill(title: "Skip Rate", value: "\(summary.skipRatePercent)%")
                    }
                }
            }

            if let topBucket = summary.bucketAllocations.first(where: { !$0.isCompleted }) ?? summary.bucketAllocations.first {
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Label(topBucket.bucket.title, systemImage: topBucket.bucket.symbolName)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(PauseFormatters.currency(Decimal(topBucket.fundedAmount), currencyCode: preferences.currencyCode, redacted: isRedacted)) / \(PauseFormatters.currency(Decimal(topBucket.bucket.targetAmount), currencyCode: preferences.currencyCode, redacted: isRedacted))")
                            .font(.caption.monospacedDigit().weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    ProgressView(value: topBucket.progressFraction)
                        .tint(.teal)
                }
            }

            if let capFraction = summary.monthlyCapProgressFraction,
               let capRemaining = summary.monthlyCapRemaining,
               preferences.monthlyDiscretionaryCap > 0 {
                let capTint: Color = summary.isOverMonthlyCap ? .red : (capFraction >= 0.75 ? .orange : .blue)
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Label("Monthly Spend Guardrail", systemImage: "gauge.with.dots.needle.33percent")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(summary.isOverMonthlyCap
                             ? "Cap exceeded (\(PauseFormatters.currency(summary.spentThisMonth, currencyCode: preferences.currencyCode, redacted: isRedacted)))"
                             : "\(PauseFormatters.currency(capRemaining, currencyCode: preferences.currencyCode, redacted: isRedacted)) room left")
                            .font(.caption.monospacedDigit().weight(.medium))
                            .foregroundStyle(capTint)
                    }
                    ProgressView(value: capFraction)
                        .tint(capTint)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }

    private func statPill(title: String, value: String) -> some View {
        HStack(spacing: 6) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption.weight(.semibold).monospacedDigit())
                .foregroundStyle(.primary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Color(.tertiarySystemGroupedBackground), in: Capsule())
    }

    private var emptyVaultCard: some View {
        VStack(spacing: 14) {
            Image(systemName: "hourglass.badge.plus")
                .font(.system(size: 40, weight: .semibold))
                .foregroundStyle(.teal)

            Text("No Active Impulse Pauses")
                .font(.headline)

            Text("Next time you feel tempted to buy something non-essential, park it here or share it from Safari to see how much work and 10-year growth it costs.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 8)

            HStack(spacing: 10) {
                Button {
                    showingNewPause = true
                } label: {
                    Label("Pause an Impulse", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.borderedProminent)
                .tint(.teal)
                .accessibilityIdentifier("emptyAddPauseButton")

                Button {
                    showingWalkAway = true
                } label: {
                    Label("30m Walk-Away", systemImage: "figure.walk")
                        .font(.subheadline.weight(.medium))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.bordered)
                .tint(.teal)
                .accessibilityIdentifier("emptyWalkAwayButton")
            }

            if allItems.isEmpty {
                Button("Load Sample Items to Explore") {
                    seedSampleItems()
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .padding(.top, 2)
                .accessibilityIdentifier("emptyLoadSamplesButton")
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 34)
        .padding(.horizontal, 20)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }

    private func initiateBuyFlow(for item: ImpulseItem, at now: Date) {
        if preferences.requirePreBuyRealityCheck {
            realityCheckItem = item
        } else {
            buyItem(item, at: now)
        }
    }

    private func skipItem(_ item: ImpulseItem, at now: Date) {
        item.markSkipped(at: now)
        LocalNotificationScheduler.shared.cancelNotification(for: item.id)
        LocalNotificationScheduler.shared.cancelReflectionNotification(for: item.id)
        try? modelContext.save()
        bankedHapticTrigger += 1

        let skippedTotal = allItems.filter { $0.status == .skipped }.count
        if ReviewPromptPolicy.shouldRequestReview(totalSkippedCount: skippedTotal, now: now) {
            ReviewPromptPolicy.recordPromptShown(milestone: skippedTotal, now: now)
            requestReview()
        }

        Task {
            await WalkAwayLiveActivityManager.shared.endWalkAway(for: item.id, finalNote: "Skipped & saved!")
        }
    }

    private func buyItem(_ item: ImpulseItem, at now: Date) {
        item.markBought(at: now)
        LocalNotificationScheduler.shared.cancelNotification(for: item.id)
        try? modelContext.save()
        Task {
            await WalkAwayLiveActivityManager.shared.endWalkAway(for: item.id, finalNote: "Decision recorded")
            await LocalNotificationScheduler.shared.schedulePostPurchaseReflection(
                for: item,
                enabled: preferences.notificationsEnabled
            )
        }
    }

    private func snoozeItem(_ item: ImpulseItem, hours: Int, at now: Date) {
        item.snooze(hours: hours, at: now)
        try? modelContext.save()
        Task {
            await LocalNotificationScheduler.shared.scheduleUnlockNotification(
                for: item,
                currencyCode: preferences.currencyCode,
                enabled: preferences.notificationsEnabled
            )
        }
    }

    private func seedSampleItems() {
        for sample in ImpulseItem.sampleItems() {
            modelContext.insert(sample)
        }
        try? modelContext.save()
    }
}
