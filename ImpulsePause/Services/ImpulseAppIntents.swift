import AppIntents
import Foundation

extension Notification.Name {
    static let openNewPauseFromShortcut = Notification.Name("impulsePause.openNewPauseFromShortcut")
}

struct PauseNewImpulseIntent: AppIntent {
    static let title: LocalizedStringResource = "Pause an Impulse"
    static let description = IntentDescription("Open Impulse Pause to start a cooling-off timer and check work-hours cost.")
    static let openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        NotificationCenter.default.post(name: .openNewPauseFromShortcut, object: nil)
        return .result()
    }
}

struct CheckImpulseSavingsIntent: AppIntent {
    static let title: LocalizedStringResource = "Check My Impulse Savings"
    static let description = IntentDescription("Read your total money saved and work hours reclaimed in Impulse Pause.")
    static let openAppWhenRun: Bool = false

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let snapshot = WidgetSnapshotStore.load()
        let message = "You have saved \(snapshot.formattedTotalSaved) and reclaimed \(snapshot.formattedHoursReclaimed) of work, with \(snapshot.readyCount) item(s) ready to decide and \(snapshot.coolingCount) cooling off."
        return .result(dialog: IntentDialog(stringLiteral: message))
    }
}

struct ImpulsePauseShortcutsProvider: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: PauseNewImpulseIntent(),
            phrases: [
                "Pause an impulse in \(.applicationName)",
                "Log an urge in \(.applicationName)"
            ],
            shortTitle: "Pause Urge",
            systemImageName: "hourglass.badge.plus"
        )
        AppShortcut(
            intent: CheckImpulseSavingsIntent(),
            phrases: [
                "Check my savings in \(.applicationName)",
                "How much have I saved in \(.applicationName)"
            ],
            shortTitle: "Check Savings",
            systemImageName: "checkmark.seal.fill"
        )
    }
}
