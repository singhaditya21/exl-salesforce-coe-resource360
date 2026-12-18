import ActivityKit
import Foundation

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

@MainActor
final class WalkAwayLiveActivityManager {
    static let shared = WalkAwayLiveActivityManager()

    var areLiveActivitiesAvailable: Bool {
        ActivityAuthorizationInfo().areActivitiesEnabled
    }

    func activeWalkAwayCount() -> Int {
        Activity<WalkAwayActivityAttributes>.activities.filter { $0.activityState == .active }.count
    }

    @discardableResult
    func startWalkAway(
        for item: ImpulseItem,
        preferences: PausePreferences
    ) async -> Bool {
        // End any previous activity for this item ID first
        await endWalkAway(for: item.id)

        guard ActivityAuthorizationInfo().areActivitiesEnabled,
              item.targetUnlockAt > .now else {
            return false
        }

        let attributes = WalkAwayActivityAttributes(
            itemIDString: item.id.uuidString,
            itemTitle: item.title,
            formattedPrice: PauseFormatters.currency(item.price, currencyCode: preferences.currencyCode),
            formattedWorkHours: preferences.formattedWorkHours(for: item.price)
        )

        let state = WalkAwayActivityAttributes.ContentState(
            startedAt: item.cooldownStartedAt,
            targetUnlockAt: item.targetUnlockAt,
            statusNote: "Step outside the store while cooling off"
        )

        let content = ActivityContent(state: state, staleDate: item.targetUnlockAt)

        do {
            _ = try Activity<WalkAwayActivityAttributes>.request(
                attributes: attributes,
                content: content,
                pushType: nil
            )
            return true
        } catch {
            return false
        }
    }

    func endWalkAway(for itemID: UUID, finalNote: String = "Walk-away complete") async {
        let idString = itemID.uuidString
        for activity in Activity<WalkAwayActivityAttributes>.activities where activity.attributes.itemIDString == idString {
            let finalState = WalkAwayActivityAttributes.ContentState(
                startedAt: activity.content.state.startedAt,
                targetUnlockAt: .now,
                statusNote: finalNote
            )
            await activity.end(ActivityContent(state: finalState, staleDate: nil), dismissalPolicy: .immediate)
        }
    }

    func endAllWalkAways() async {
        for activity in Activity<WalkAwayActivityAttributes>.activities {
            let finalState = WalkAwayActivityAttributes.ContentState(
                startedAt: activity.content.state.startedAt,
                targetUnlockAt: .now,
                statusNote: "Ended"
            )
            await activity.end(ActivityContent(state: finalState, staleDate: nil), dismissalPolicy: .immediate)
        }
    }
}
