import XCTest

final class ImpulsePauseUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testOnboardingAndCreateNewImpulsePauseFlow() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting", "--show-onboarding"]
        app.launch()

        // 1. Complete first-run onboarding sheet
        let onboardingStart = app.buttons["onboardingStartButton"]
        XCTAssertTrue(onboardingStart.waitForExistence(timeout: 8), "Onboarding start button should appear on fresh launch")
        onboardingStart.tap()

        // 2. Verify empty Pause Vault and tap Pause an Impulse
        let emptyAddButton = app.buttons["emptyAddPauseButton"]
        XCTAssertTrue(emptyAddButton.waitForExistence(timeout: 5))
        emptyAddButton.tap()

        // 3. Fill price & item title, verify live work-hours computation
        let priceField = app.textFields["priceTextField"]
        XCTAssertTrue(priceField.waitForExistence(timeout: 5))
        priceField.tap()
        priceField.typeText("160")

        let workHoursLabel = app.staticTexts["liveWorkHoursLabel"]
        XCTAssertTrue(workHoursLabel.waitForExistence(timeout: 3))
        XCTAssertTrue(workHoursLabel.label.contains("4.0 hrs of work"), "Expected 4.0 hrs of work at default $40/hr, got: \(workHoursLabel.label)")

        let titleField = app.textFields["titleTextField"]
        titleField.tap()
        titleField.typeText("Wireless Mechanical Keyboard")

        let saveButton = app.buttons["savePauseButton"]
        XCTAssertTrue(saveButton.isEnabled)
        saveButton.tap()

        // 4. Verify new item appears under Cooling Off in Vault
        XCTAssertTrue(app.staticTexts["Wireless Mechanical Keyboard"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testSeededVaultSkipDecisionAndTabNavigation() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting", "--skip-onboarding", "--seed-sample-data"]
        app.launch()

        // 1. Ready-to-decide sample item ("Mechanical Keycap Set") should appear in Vault
        let readyCardTitle = app.staticTexts["Mechanical Keycap Set"]
        XCTAssertTrue(readyCardTitle.waitForExistence(timeout: 6))

        // Open item detail sheet and tap Skip & Bank Savings
        readyCardTitle.tap()
        let skipButton = app.buttons["detailSkipAndBankButton"]
        XCTAssertTrue(skipButton.waitForExistence(timeout: 5))
        skipButton.tap()

        // 2. Navigate to Insights tab and verify Total Saved reflects skipped items ($210 + $150 + $95 + $129 = $584)
        app.tabBars.buttons["Insights"].tap()
        let totalSaved = app.staticTexts["insightsTotalSavedLabel"]
        XCTAssertTrue(totalSaved.waitForExistence(timeout: 5))
        XCTAssertTrue(totalSaved.label.contains("584"), "Expected total saved to include newly banked $129 item ($584), got: \(totalSaved.label)")

        // 3. Navigate to History tab and verify resolved item appears
        app.tabBars.buttons["History"].tap()
        XCTAssertTrue(app.staticTexts["Mechanical Keycap Set"].waitForExistence(timeout: 5))
    }
}
