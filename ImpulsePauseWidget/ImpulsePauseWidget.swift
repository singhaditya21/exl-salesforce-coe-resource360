import Foundation
import SwiftUI
import WidgetKit

struct WidgetActiveItemPayload: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let title: String
    let formattedPrice: String
    let categorySymbol: String
    let targetUnlockAt: Date
    let isReady: Bool
}

struct WidgetVaultPayload: Codable, Equatable, Sendable {
    let updatedAt: Date
    let formattedTotalSaved: String
    let formattedSavedThisMonth: String
    let formattedHoursReclaimed: String
    let skipRatePercent: Int
    let currentSkipStreak: Int
    let readyCount: Int
    let coolingCount: Int
    let goalTitle: String?
    let goalProgressFraction: Double?
    let topItems: [WidgetActiveItemPayload]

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
        let groupID = "group.com.adityasingh.ImpulsePause"
        let fileName = "widget-vault-snapshot.json"
        let url = FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: groupID)?
            .appendingPathComponent(fileName)

        guard let url, let data = try? Data(contentsOf: url) else {
            return .empty
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return (try? decoder.decode(WidgetVaultPayload.self, from: data)) ?? .empty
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
        HStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                Label("Impulse Pause", systemImage: "hourglass")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.teal)

                Text(entry.payload.formattedTotalSaved)
                    .font(.system(size: 28, weight: .bold, design: .rounded).monospacedDigit())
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

            VStack(alignment: .leading, spacing: 8) {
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
                        VStack(alignment: .leading, spacing: 2) {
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
                                Text("Ready to decide")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(.orange)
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

@main
struct ImpulsePauseWidget: Widget {
    let kind: String = "ImpulsePauseWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: ImpulsePauseTimelineProvider()) { entry in
            ImpulsePauseWidgetView(entry: entry)
        }
        .configurationDisplayName("Impulse Pause")
        .description("Track total savings and active cooling-off timers right on your Home or Lock Screen.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}
