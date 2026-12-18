import SwiftData
import SwiftUI
import UIKit

struct ItemDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let item: ImpulseItem
    let preferences: PausePreferences
    let isRedacted: Bool
    var onBankedSavings: () -> Void = {}

    @State private var showingDeleteConfirmation = false
    @State private var showingEditSheet = false

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 1.0)) { context in
                let now = context.date
                let state = item.displayState(at: now)
                let isReady = state == .readyToDecide

                ScrollView {
                    VStack(spacing: 20) {
                        headerCard(now: now, state: state, isReady: isReady)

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
            .confirmationDialog(
                "Delete this item permanently?",
                isPresented: $showingDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Delete Item", role: .destructive) {
                    LocalNotificationScheduler.shared.cancelNotification(for: item.id)
                    modelContext.delete(item)
                    try? modelContext.save()
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    private func headerCard(now: Date, state: ItemDisplayState, isReady: Bool) -> some View {
        VStack(spacing: 14) {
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

                Text("Equals \(preferences.formattedWorkHours(for: item.price))")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if state == .cooling {
                Label(PauseFormatters.remainingDuration(item.remainingSeconds(at: now)), systemImage: "timer")
                    .font(.subheadline.monospacedDigit().weight(.semibold))
                    .foregroundStyle(.teal)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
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
                    item.markSkipped(at: now)
                    LocalNotificationScheduler.shared.cancelNotification(for: item.id)
                    try? modelContext.save()
                    onBankedSavings()
                    dismiss()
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
                    item.markBought(at: now)
                    LocalNotificationScheduler.shared.cancelNotification(for: item.id)
                    try? modelContext.save()
                    dismiss()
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
