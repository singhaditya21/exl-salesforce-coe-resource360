import SwiftData
import SwiftUI

struct HistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ImpulseItem.createdAt, order: .reverse) private var items: [ImpulseItem]

    let preferences: PausePreferences
    @Binding var isRedacted: Bool

    @State private var filter: HistoryFilter = .all
    @State private var searchText: String = ""
    @State private var selectedItem: ImpulseItem?
    @State private var showingSettings = false

    enum HistoryFilter: String, CaseIterable, Identifiable {
        case all = "All"
        case skipped = "Saved"
        case mindful = "Mindful"
        case early = "Early"

        var id: String { rawValue }
    }

    private var filteredItems: [ImpulseItem] {
        items
            .filter { $0.status.isResolved }
            .filter { item in
                switch filter {
                case .all: return true
                case .skipped: return item.status == .skipped
                case .mindful: return item.status == .boughtMindfully
                case .early: return item.status == .boughtEarly
                }
            }
            .filter { item in
                guard !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                    return true
                }
                let query = searchText.lowercased()
                return item.title.lowercased().contains(query)
                    || item.notes.lowercased().contains(query)
                    || item.category.title.lowercased().contains(query)
                    || item.trigger.title.lowercased().contains(query)
            }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Filter", selection: $filter) {
                        ForEach(HistoryFilter.allCases) { option in
                            Text(option.rawValue).tag(option)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                }

                if filteredItems.isEmpty {
                    Section {
                        ContentUnavailableView(
                            "No Past Decisions Yet",
                            systemImage: "tray",
                            description: Text("Items you skip or purchase after cooling off will appear here.")
                        )
                        .padding(.vertical, 16)
                    }
                } else {
                    Section("Resolved Items (\(filteredItems.count))") {
                        ForEach(filteredItems) { item in
                            Button {
                                selectedItem = item
                            } label: {
                                historyRow(for: item)
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                if item.status.isPurchased {
                                    Button {
                                        ratePurchase(item, as: .worthIt)
                                    } label: {
                                        Label("Mark Worth It", systemImage: "hand.thumbsup.fill")
                                    }
                                    Button {
                                        ratePurchase(item, as: .regretted)
                                    } label: {
                                        Label("Mark Regretted", systemImage: "hand.thumbsdown.fill")
                                    }
                                }
                                Button {
                                    reopen(item)
                                } label: {
                                    Label("Re-pause Item", systemImage: "arrow.uturn.backward")
                                }
                            }
                            .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                Button {
                                    reopen(item)
                                } label: {
                                    Label("Re-pause", systemImage: "arrow.uturn.backward")
                                }
                                .tint(.teal)
                            }
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    LocalNotificationScheduler.shared.cancelReflectionNotification(for: item.id)
                                    modelContext.delete(item)
                                    try? modelContext.save()
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("History")
            .searchable(text: $searchText, prompt: "Search past decisions")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingSettings = true
                    } label: {
                        Label("Settings", systemImage: "gearshape.fill")
                    }
                    .accessibilityIdentifier("openSettingsButton")
                }
            }
            .sheet(item: $selectedItem) { item in
                ItemDetailSheet(
                    item: item,
                    preferences: preferences,
                    isRedacted: isRedacted
                )
            }
            .sheet(isPresented: $showingSettings) {
                SettingsSheet(items: items)
            }
        }
    }

    private func historyRow(for item: ImpulseItem) -> some View {
        HStack(spacing: 12) {
            Image(systemName: item.category.symbolName)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(item.category.tint)
                .frame(width: 36, height: 36)
                .background(item.category.tint.opacity(0.15), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)

                HStack(spacing: 5) {
                    Text("\((item.resolvedAt ?? item.createdAt).formatted(date: .abbreviated, time: .omitted)) · \(item.trigger.title)")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    if let reflection = item.purchaseReflection {
                        Label(reflection.title, systemImage: reflection.symbolName)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(reflection.tint)
                    }
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 4) {
                Text(PauseFormatters.currency(item.price, currencyCode: preferences.currencyCode, redacted: isRedacted))
                    .font(.subheadline.bold().monospacedDigit())
                    .foregroundStyle(item.status == .skipped ? .teal : .primary)

                Text(item.status.title)
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(statusBadgeColor(for: item.status).opacity(0.15), in: Capsule())
                    .foregroundStyle(statusBadgeColor(for: item.status))
            }
        }
        .padding(.vertical, 2)
    }

    private func statusBadgeColor(for status: ResolutionStatus) -> Color {
        switch status {
        case .skipped: return .teal
        case .boughtMindfully: return .blue
        case .boughtEarly: return .orange
        case .cooling: return .secondary
        }
    }

    private func ratePurchase(_ item: ImpulseItem, as reflection: PurchaseReflection) {
        item.recordReflection(reflection)
        LocalNotificationScheduler.shared.cancelReflectionNotification(for: item.id)
        try? modelContext.save()
    }

    private func reopen(_ item: ImpulseItem) {
        item.reopen(durationHours: preferences.defaultDurationHours)
        LocalNotificationScheduler.shared.cancelReflectionNotification(for: item.id)
        try? modelContext.save()
        Task {
            await LocalNotificationScheduler.shared.scheduleUnlockNotification(
                for: item,
                currencyCode: preferences.currencyCode,
                enabled: preferences.notificationsEnabled
            )
        }
    }
}
