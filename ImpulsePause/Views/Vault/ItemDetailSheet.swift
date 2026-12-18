import StoreKit
import SwiftData
import SwiftUI
import UIKit

struct ItemDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.requestReview) private var requestReview
    @Query private var allItems: [ImpulseItem]

    let item: ImpulseItem
    let preferences: PausePreferences
    let isRedacted: Bool
    var onBankedSavings: () -> Void = {}

    @State private var showingDeleteConfirmation = false
    @State private var showingEditSheet = false
    @State private var showingRealityCheck = false

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 1.0)) { context in
                let now = context.date
                let state = item.displayState(at: now)
                let isReady = state == .readyToDecide

                ScrollView {
                    VStack(spacing: 20) {
                        headerCard(now: now, state: state, isReady: isReady)

                        if item.status.isPurchased {
                            reflectionCheckInCard
                        }

                        if !item.notes.isEmpty {
                            VStack(alignment: .leading, spacing: 6) {
                                Label("What you noted when pausing", systemImage: "quote.opening")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                Text(item.notes)
                                    .font(.subheadline)
                                    .foregroundStyle(.primary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .padding(16)
                            .background(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .fill(Color(.secondarySystemGroupedBackground))
                            )
                        }

                        if let urlString = item.sourceURLString,
                           let url = URL(string: urlString),
                           url.scheme != nil {
                            Link(destination: url) {
                                HStack {
                                    Label("Open Saved Product Page", systemImage: "safari.fill")
                                        .font(.subheadline.weight(.medium))
                                    Spacer()
                                    Image(systemName: "arrow.up.right")
                                        .font(.caption.weight(.bold))
                                }
                                .padding(14)
                                .background(
                                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                                        .fill(Color(.secondarySystemGroupedBackground))
                                )
                            }
                        }

                        metadataCard

                        actionSection(now: now, state: state, isReady: isReady)
                    }
                    .padding(16)
                }
                .background(Color(.systemGroupedBackground))
            }
            .navigationTitle("Pause Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Edit") {
                        showingEditSheet = true
                    }
                    .accessibilityIdentifier("editItemButton")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showingEditSheet) {
                NewPauseSheet(preferences: preferences, editingItem: item)
            }
            .sheet(isPresented: $showingRealityCheck) {
                RealityCheckSheet(
                    item: item,
                    preferences: preferences,
                    onSkipAndSave: {
                        skipItem(at: .now)
                    },
                    onConfirmBought: {
                        confirmPurchase(at: .now)
                    }
                )
            }
            .confirmationDialog(
                "Delete this item permanently?",
                isPresented: $showingDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Delete Item", role: .destructive) {
                    LocalNotificationScheduler.shared.cancelNotification(for: item.id)
                    LocalNotificationScheduler.shared.cancelReflectionNotification(for: item.id)
                    modelContext.delete(item)
                    try? modelContext.save()
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    private func headerCard(now: Date, state: ItemDisplayState, isReady: Bool) -> some View {
        let compoundedValue = preferences.compoundedFutureValue(for: item.price)

        return VStack(spacing: 14) {
            if let data = item.photoData, let uiImage = UIImage(data: data) {
                Image(uiImage: uiImage)
                    .resizable()
                    .scaledToFill()
                    .frame(height: 180)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            } else {
                CountdownRingView(
                    progress: item.progressFraction(at: now),
                    isReady: isReady,
                    symbolName: item.category.symbolName,
                    tint: item.category.tint,
                    size: 76,
                    lineWidth: 6.5
                )
                .padding(.top, 4)
            }

            VStack(spacing: 6) {
                Text(state.badgeTitle.uppercased())
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background((isReady ? Color.orange : item.category.tint).opacity(0.16), in: Capsule())
                    .foregroundStyle(isReady ? .orange : item.category.tint)

                Text(item.title)
                    .font(.title3.bold())
                    .multilineTextAlignment(.center)

                Text(PauseFormatters.currency(item.price, currencyCode: preferences.currencyCode, redacted: isRedacted))
                    .font(.system(size: 30, weight: .bold, design: .rounded).monospacedDigit())

                Text("Equals \(preferences.formattedWorkHours(for: item.price)) · \(preferences.compoundingYears)yr value: \(PauseFormatters.currency(compoundedValue, currencyCode: preferences.currencyCode, redacted: isRedacted))")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }

            if state == .cooling {
                Label(PauseFormatters.remainingDuration(item.remainingSeconds(at: now)), systemImage: "timer")
                    .font(.subheadline.monospacedDigit().weight(.semibold))
                    .foregroundStyle(.teal)

                if item.remainingSeconds(at: now) <= 8 * 3600 {
                    Button {
                        Task {
                            await WalkAwayLiveActivityManager.shared.startWalkAway(for: item, preferences: preferences)
                        }
                    } label: {
                        Label("Pin to Dynamic Island", systemImage: "figure.walk.motion")
                            .font(.caption.weight(.semibold))
                    }
                    .buttonStyle(.bordered)
                    .tint(.teal)
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }

    private var reflectionCheckInCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Post-Purchase Check-In: Still Worth It?", systemImage: "sparkles")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                ForEach(PurchaseReflection.allCases) { option in
                    let selected = item.purchaseReflection == option
                    Button {
                        item.recordReflection(selected ? nil : option)
                        LocalNotificationScheduler.shared.cancelReflectionNotification(for: item.id)
                        try? modelContext.save()
                    } label: {
                        Label(option.title, systemImage: option.symbolName)
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(selected ? option.tint.opacity(0.2) : Color(.tertiarySystemGroupedBackground))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .strokeBorder(selected ? option.tint : .clear, lineWidth: 1.5)
                            )
                            .foregroundStyle(selected ? option.tint : .primary)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }

    private var metadataCard: some View {
        VStack(spacing: 12) {
            detailRow(label: "Category", value: item.category.title, symbol: item.category.symbolName)
            Divider()
            detailRow(label: "Urge Trigger", value: item.trigger.title, symbol: item.trigger.symbolName)
            Divider()
            detailRow(label: "Paused On", value: item.createdAt.formatted(date: .abbreviated, time: .shortened), symbol: "calendar")
            Divider()
            detailRow(label: "Unlocks At", value: item.targetUnlockAt.formatted(date: .abbreviated, time: .shortened), symbol: "lock.open")
            if item.snoozeCount > 0 {
                Divider()
                detailRow(label: "Times Snoozed", value: "\(item.snoozeCount)×", symbol: "zzz")
            }
            if let resolvedAt = item.resolvedAt {
                Divider()
                detailRow(label: "Decided On", value: resolvedAt.formatted(date: .abbreviated, time: .shortened), symbol: "checkmark.circle")
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }

    private func detailRow(label: String, value: String, symbol: String) -> some View {
        HStack {
            Label(label, systemImage: symbol)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.medium))
        }
    }

    @ViewBuilder
    private func actionSection(now: Date, state: ItemDisplayState, isReady: Bool) -> some View {
        VStack(spacing: 10) {
            if !item.status.isResolved {
                Button {
                    skipItem(at: now)
                } label: {
                    Label("Skip & Bank Savings", systemImage: "checkmark.seal.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .tint(.teal)
                .accessibilityIdentifier("detailSkipAndBankButton")

                HStack(spacing: 10) {
                    Button {
                        snooze(hours: 48, at: now)
                    } label: {
                        Label("Snooze +48h", systemImage: "clock.badge.plus")
                            .font(.subheadline.weight(.medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 4)
                    }
                    .buttonStyle(.bordered)

                    Button {
                        snooze(hours: 168, at: now)
                    } label: {
                        Label("Snooze +7d", systemImage: "calendar.badge.plus")
                            .font(.subheadline.weight(.medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 4)
                    }
                    .buttonStyle(.bordered)
                }

                Button {
                    if preferences.requirePreBuyRealityCheck {
                        showingRealityCheck = true
                    } else {
                        confirmPurchase(at: now)
                    }
                } label: {
                    Text(isReady ? "Mark as Mindful Purchase" : "I Bought It Early")
                        .font(.subheadline.weight(.medium))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.bordered)
            } else {
                Button {
                    item.reopen(durationHours: preferences.defaultDurationHours, at: now)
                    LocalNotificationScheduler.shared.cancelReflectionNotification(for: item.id)
                    try? modelContext.save()
                    Task {
                        await LocalNotificationScheduler.shared.scheduleUnlockNotification(
                            for: item,
                            currencyCode: preferences.currencyCode,
                            enabled: preferences.notificationsEnabled
                        )
                    }
                    dismiss()
                } label: {
                    Label("Put Back Into Cooling-Off", systemImage: "arrow.uturn.backward.circle")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 4)
                }
                .buttonStyle(.bordered)
            }

            Button(role: .destructive) {
                showingDeleteConfirmation = true
            } label: {
                Label("Delete Item", systemImage: "trash")
                    .font(.subheadline)
                    .padding(.top, 6)
            }
        }
    }

    private func skipItem(at now: Date) {
        item.markSkipped(at: now)
        LocalNotificationScheduler.shared.cancelNotification(for: item.id)
        LocalNotificationScheduler.shared.cancelReflectionNotification(for: item.id)
        try? modelContext.save()
        onBankedSavings()

        let skippedTotal = allItems.filter { $0.status == .skipped }.count
        if ReviewPromptPolicy.shouldRequestReview(totalSkippedCount: skippedTotal, now: now) {
            ReviewPromptPolicy.recordPromptShown(milestone: skippedTotal, now: now)
            requestReview()
        }

        Task {
            await WalkAwayLiveActivityManager.shared.endWalkAway(for: item.id, finalNote: "Skipped & saved!")
        }
        dismiss()
    }

    private func confirmPurchase(at now: Date) {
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
        dismiss()
    }

    private func snooze(hours: Int, at now: Date) {
        item.snooze(hours: hours, at: now)
        try? modelContext.save()
        Task {
            await LocalNotificationScheduler.shared.scheduleUnlockNotification(
                for: item,
                currencyCode: preferences.currencyCode,
                enabled: preferences.notificationsEnabled
            )
        }
        dismiss()
    }
}
