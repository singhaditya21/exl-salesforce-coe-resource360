import ActivityKit
import AppIntents
import Foundation
import SwiftUI
import WidgetKit

struct WalkAwayActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable, Sendable {
        var startedAt: Date
        var targetUnlockAt: Date
        var statusNote: String
    }

    var itemIDString: String
    var itemTitle: String
    var formattedPrice: String
    var formattedWorkHours: String
}

struct WidgetActiveItemPayload: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let title: String
    let formattedPrice: String
    let categorySymbol: String
    var targetUnlockAt: Date
    var isReady: Bool
}

struct WidgetVaultPayload: Codable, Equatable, Sendable {
    var updatedAt: Date
    var formattedTotalSaved: String
    var formattedSavedThisMonth: String
    var formattedHoursReclaimed: String
    var skipRatePercent: Int
    var currentSkipStreak: Int
    var readyCount: Int
    var coolingCount: Int
    var goalTitle: String?
    var goalProgressFraction: Double?
    var topItems: [WidgetActiveItemPayload]

    static let groupID = "group.com.adityasingh.ImpulsePause"
    static let snapshotFileName = "widget-vault-snapshot.json"
    static let actionQueueFileName = "shared-action-inbox.json"

    static let sample = WidgetVaultPayload(
        updatedAt: .now,
        formattedTotalSaved: "$455",
        formattedSavedThisMonth: "$360",
        formattedHoursReclaimed: "11.4 hrs",
        skipRatePercent: 75,
        currentSkipStreak: 3,
        readyCount: 1,
        coolingCount: 2,
        goalTitle: "Freedom Buffer",
        goalProgressFraction: 0.455,
        topItems: [
            WidgetActiveItemPayload(
                id: UUID(),
                title: "Mechanical Keycap Set",
                formattedPrice: "$129",
                categorySymbol: "desktopcomputer",
                targetUnlockAt: .now.addingTimeInterval(-3600),
                isReady: true
            ),
            WidgetActiveItemPayload(
                id: UUID(),
                title: "Trail Running Vest",
                formattedPrice: "$145",
                categorySymbol: "tshirt.fill",
                targetUnlockAt: .now.addingTimeInterval(44 * 3600),
                isReady: false
            )
        ]
    )

    static let empty = WidgetVaultPayload(
        updatedAt: .now,
        formattedTotalSaved: "$0",
        formattedSavedThisMonth: "$0",
        formattedHoursReclaimed: "0 hrs",
        skipRatePercent: 0,
        currentSkipStreak: 0,
        readyCount: 0,
        coolingCount: 0,
        goalTitle: nil,
        goalProgressFraction: nil,
        topItems: []
    )

    static func loadFromSharedContainer() -> WidgetVaultPayload {
        let url = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: groupID)?
            .appendingPathComponent(snapshotFileName)

        guard let url, let data = try? Data(contentsOf: url) else {
            return .empty
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode(WidgetVaultPayload.self, from: data)) ?? .empty
    }

    func saveToSharedContainer() {
        guard let url = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: Self.groupID)?
            .appendingPathComponent(Self.snapshotFileName) else {
            return
        }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        if let data = try? encoder.encode(self) {
            try? data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        }
    }
}

private struct WidgetPendingSharedImpulse: Codable, Sendable {
    let id: UUID
    let title: String
    let priceCents: Int64
    let categoryRaw: String
    let triggerRaw: String
    let durationHours: Int
    let notes: String
    let sourceURLString: String?
    let createdAt: Date
}

private enum WidgetQueuedAction: Codable, Sendable {
    case skipItem(id: UUID, actedAt: Date)
    case snoozeItem(id: UUID, hours: Int, actedAt: Date)
}

private struct WidgetSharedQueueEnvelope: Codable, Sendable {
    var pendingImpulses: [WidgetPendingSharedImpulse]
    var pendingWidgetActions: [WidgetQueuedAction]
}

private enum WidgetActionQueueWriter {
    static func append(_ action: WidgetQueuedAction) {
        guard let url = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: WidgetVaultPayload.groupID)?
            .appendingPathComponent(WidgetVaultPayload.actionQueueFileName) else {
            return
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        var queue: WidgetSharedQueueEnvelope
        if let data = try? Data(contentsOf: url),
           let decoded = try? decoder.decode(WidgetSharedQueueEnvelope.self, from: data) {
            queue = decoded
        } else {
            queue = WidgetSharedQueueEnvelope(pendingImpulses: [], pendingWidgetActions: [])
        }
        queue.pendingWidgetActions.append(action)

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        if let encoded = try? encoder.encode(queue) {
            try? encoded.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        }
    }
}

struct WidgetQuickSkipIntent: AppIntent {
    static let title: LocalizedStringResource = "Skip Ready Impulse"
    static let description = IntentDescription("Skip the ready item and bank the savings directly from the widget.")

    @Parameter(title: "Item ID")
    var itemIDString: String

    init() {
        self.itemIDString = ""
    }

    init(itemIDString: String) {
        self.itemIDString = itemIDString
    }

    func perform() async throws -> some IntentResult {
        guard let uuid = UUID(uuidString: itemIDString) else {
            return .result()
        }
        WidgetActionQueueWriter.append(.skipItem(id: uuid, actedAt: .now))

        var payload = WidgetVaultPayload.loadFromSharedContainer()
        payload.topItems.removeAll { $0.id == uuid }
        payload.readyCount = max(0, payload.readyCount - 1)
        payload.currentSkipStreak += 1
        payload.updatedAt = .now
        payload.saveToSharedContainer()
        return .result()
    }
}

struct WidgetQuickSnoozeIntent: AppIntent {
    static let title: LocalizedStringResource = "Snooze Impulse +48h"
    static let description = IntentDescription("Extend the cooling-off period by 48 hours directly from the widget.")

    @Parameter(title: "Item ID")
    var itemIDString: String

    init() {
        self.itemIDString = ""
    }

    init(itemIDString: String) {
        self.itemIDString = itemIDString
    }

    func perform() async throws -> some IntentResult {
        guard let uuid = UUID(uuidString: itemIDString) else {
            return .result()
        }
        let now = Date.now
        WidgetActionQueueWriter.append(.snoozeItem(id: uuid, hours: 48, actedAt: now))

        var payload = WidgetVaultPayload.loadFromSharedContainer()
        if let idx = payload.topItems.firstIndex(where: { $0.id == uuid }) {
            payload.topItems[idx].isReady = false
            payload.topItems[idx].targetUnlockAt = now.addingTimeInterval(48 * 3600)
            payload.readyCount = max(0, payload.readyCount - 1)
            payload.coolingCount += 1
        }
        payload.updatedAt = now
        payload.saveToSharedContainer()
        return .result()
    }
}

struct ImpulsePauseWidgetEntry: TimelineEntry {
    let date: Date
    let payload: WidgetVaultPayload
}

struct ImpulsePauseTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> ImpulsePauseWidgetEntry {
        ImpulsePauseWidgetEntry(date: .now, payload: .sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (ImpulsePauseWidgetEntry) -> Void) {
        let data = context.isPreview ? WidgetVaultPayload.sample : WidgetVaultPayload.loadFromSharedContainer()
        completion(ImpulsePauseWidgetEntry(date: .now, payload: data))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ImpulsePauseWidgetEntry>) -> Void) {
        let now = Date.now
        let payload = WidgetVaultPayload.loadFromSharedContainer()
        let entry = ImpulsePauseWidgetEntry(date: now, payload: payload)

        let nextUnlock = payload.topItems
            .map(\.targetUnlockAt)
            .filter { $0 > now }
            .min()

        let fallbackRefresh = now.addingTimeInterval(30 * 60)
        let refreshDate = min(nextUnlock ?? fallbackRefresh, fallbackRefresh)
        completion(Timeline(entries: [entry], policy: .after(refreshDate)))
    }
}

struct ImpulsePauseWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: ImpulsePauseWidgetEntry

    var body: some View {
        switch family {
        case .systemMedium:
            mediumWidget
        case .accessoryCircular:
            circularAccessory
        case .accessoryRectangular:
            rectangularAccessory
        default:
            smallWidget
        }
    }

    private var smallWidget: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: "hourglass")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.teal)
                Text("Saved")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                if entry.payload.readyCount > 0 {
                    Text("\(entry.payload.readyCount) ready")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.orange.opacity(0.18), in: Capsule())
                        .foregroundStyle(.orange)
                }
            }

            Text(entry.payload.formattedTotalSaved)
                .font(.system(size: 26, weight: .bold, design: .rounded).monospacedDigit())
                .foregroundStyle(.teal)
                .minimumScaleFactor(0.7)
                .lineLimit(1)

            Text("\(entry.payload.formattedHoursReclaimed) reclaimed")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)

            Spacer(minLength: 2)

            if let top = entry.payload.topItems.first {
                VStack(alignment: .leading, spacing: 2) {
                    Text(top.title)
                        .font(.caption.weight(.semibold))
                        .lineLimit(1)
                    if top.isReady || top.targetUnlockAt <= entry.date {
                        Text("Ready to decide →")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.orange)
                    } else {
                        Text(top.targetUnlockAt, style: .relative)
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            } else {
                Text("Tap + to pause an urge")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .widgetURL(URL(string: "impulsepause://vault"))
        .containerBackground(.fill.tertiary, for: .widget)
    }

    private var mediumWidget: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                Label("Impulse Pause", systemImage: "hourglass")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.teal)

                Text(entry.payload.formattedTotalSaved)
                    .font(.system(size: 26, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Text("\(entry.payload.formattedHoursReclaimed) reclaimed")
                    .font(.caption2)
                    .foregroundStyle(.secondary)

                if let fraction = entry.payload.goalProgressFraction {
                    ProgressView(value: fraction)
                        .tint(.teal)
                }

                Spacer(minLength: 2)

                if let newURL = URL(string: "impulsepause://new") {
                    Link(destination: newURL) {
                        Label("Pause Urge", systemImage: "plus.circle.fill")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.teal.opacity(0.16), in: Capsule())
                            .foregroundStyle(.teal)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                if entry.payload.topItems.isEmpty {
                    Spacer()
                    Text("No urges cooling off.")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                    Text("Enjoy the calm.")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                    Spacer()
                } else {
                    ForEach(entry.payload.topItems.prefix(2)) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Image(systemName: item.categorySymbol)
                                    .font(.caption2)
                                    .foregroundStyle(.teal)
                                Text(item.title)
                                    .font(.caption.weight(.semibold))
                                    .lineLimit(1)
                                Spacer(minLength: 4)
                                Text(item.formattedPrice)
                                    .font(.caption.bold().monospacedDigit())
                            }

                            if item.isReady || item.targetUnlockAt <= entry.date {
                                HStack(spacing: 6) {
                                    Button(intent: WidgetQuickSkipIntent(itemIDString: item.id.uuidString)) {
                                        Text("Skip & Save")
                                            .font(.caption2.weight(.bold))
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 3)
                                            .background(Color.teal, in: Capsule())
                                            .foregroundStyle(.white)
                                    }
                                    .buttonStyle(.plain)

                                    Button(intent: WidgetQuickSnoozeIntent(itemIDString: item.id.uuidString)) {
                                        Text("+48h")
                                            .font(.caption2.weight(.semibold))
                                            .padding(.horizontal, 7)
                                            .padding(.vertical, 3)
                                            .background(Color.primary.opacity(0.1), in: Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            } else {
                                Text(item.targetUnlockAt, style: .relative)
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(7)
                        .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    }
                    Spacer(minLength: 0)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .widgetURL(URL(string: "impulsepause://vault"))
        .containerBackground(.fill.tertiary, for: .widget)
    }

    private var circularAccessory: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 1) {
                Image(systemName: entry.payload.readyCount > 0 ? "bell.badge.fill" : "hourglass")
                    .font(.caption.weight(.bold))
                Text("\(entry.payload.readyCount + entry.payload.coolingCount)")
                    .font(.headline.monospacedDigit())
            }
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }

    private var rectangularAccessory: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Saved \(entry.payload.formattedTotalSaved)")
                .font(.headline.monospacedDigit())
                .lineLimit(1)
            if let top = entry.payload.topItems.first {
                Text(top.title)
                    .font(.caption)
                    .lineLimit(1)
                if top.isReady || top.targetUnlockAt <= entry.date {
                    Text("Ready to decide")
                        .font(.caption2.weight(.semibold))
                } else {
                    Text(top.targetUnlockAt, style: .relative)
                        .font(.caption2)
                }
            } else {
                Text("\(entry.payload.formattedHoursReclaimed) reclaimed")
                    .font(.caption)
            }
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }
}

struct ImpulsePauseWidget: Widget {
    let kind: String = "ImpulsePauseWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ImpulsePauseTimelineProvider()) { entry in
            ImpulsePauseWidgetView(entry: entry)
        }
        .configurationDisplayName("Impulse Pause")
        .description("Track total savings and act on ready items right on your Home or Lock Screen.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}

struct WalkAwayLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WalkAwayActivityAttributes.self) { context in
            // Lock Screen / Banner Live Activity UI
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("IN-STORE WALK-AWAY", systemImage: "figure.walk.motion")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.teal)
                    Spacer()
                    Text("\(context.attributes.formattedPrice) · \(context.attributes.formattedWorkHours)")
                        .font(.caption.weight(.semibold).monospacedDigit())
                        .foregroundStyle(.secondary)
                }

                HStack(alignment: .firstTextBaseline) {
                    Text(context.attributes.itemTitle)
                        .font(.headline)
                        .lineLimit(1)

                    Spacer()

                    if context.state.targetUnlockAt > .now {
                        Text(timerInterval: context.state.startedAt...context.state.targetUnlockAt, countsDown: true)
                            .font(.title3.bold().monospacedDigit())
                            .foregroundStyle(.teal)
                    } else {
                        Text("Ready")
                            .font(.subheadline.bold())
                            .foregroundStyle(.orange)
                    }
                }

                if context.state.targetUnlockAt > context.state.startedAt {
                    ProgressView(
                        timerInterval: context.state.startedAt...context.state.targetUnlockAt,
                        countsDown: true
                    ) {
                        EmptyView()
                    } currentValueLabel: {
                        EmptyView()
                    }
                    .tint(.teal)
                }
            }
            .padding(16)
            .widgetURL(URL(string: "impulsepause://vault"))
            .activityBackgroundTint(Color(.secondarySystemBackground))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label("Walk-Away", systemImage: "figure.walk.motion")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.teal)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.attributes.formattedPrice)
                        .font(.subheadline.bold().monospacedDigit())
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.attributes.itemTitle)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 6) {
                        HStack {
                            Text(context.attributes.formattedWorkHours)
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            Spacer()
                            if context.state.targetUnlockAt > .now {
                                Text(timerInterval: context.state.startedAt...context.state.targetUnlockAt, countsDown: true)
                                    .font(.caption.bold().monospacedDigit())
                                    .foregroundStyle(.teal)
                            }
                        }
                        if context.state.targetUnlockAt > context.state.startedAt {
                            ProgressView(
                                timerInterval: context.state.startedAt...context.state.targetUnlockAt,
                                countsDown: true
                            ) {
                                EmptyView()
                            } currentValueLabel: {
                                EmptyView()
                            }
                            .tint(.teal)
                        }
                    }
                }
            } compactLeading: {
                Image(systemName: "figure.walk")
                    .foregroundStyle(.teal)
            } compactTrailing: {
                if context.state.targetUnlockAt > .now {
                    Text(timerInterval: context.state.startedAt...context.state.targetUnlockAt, countsDown: true)
                        .font(.caption2.bold().monospacedDigit())
                        .foregroundStyle(.teal)
                        .frame(maxWidth: 48)
                } else {
                    Image(systemName: "bell.badge.fill")
                        .foregroundStyle(.orange)
                }
            } minimal: {
                Image(systemName: "figure.walk")
                    .foregroundStyle(.teal)
            }
            .widgetURL(URL(string: "impulsepause://vault"))
        }
    }
}

@main
struct ImpulsePauseWidgetBundle: WidgetBundle {
    var body: some Widget {
        ImpulsePauseWidget()
        WalkAwayLiveActivityWidget()
    }
}
