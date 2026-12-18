import XCTest

final class ImpulsePauseUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testOnboardingPriceScannerAndCompoundingFlow() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting", "--show-onboarding"]
        app.launch()

        // 1. Complete first-run onboarding sheet
        let onboardingStart = app.buttons["onboardingStartButton"]
        XCTAssertTrue(onboardingStart.waitForExistence(timeout: 8))
        onboardingStart.tap()

        // 2. Open New Pause sheet
        let emptyAddButton = app.buttons["emptyAddPauseButton"]
        XCTAssertTrue(emptyAddButton.waitForExistence(timeout: 5))
        emptyAddButton.tap()

        // 3. Test In-Store Price Tag Scanner simulation & compounding pill
        let scanButton = app.buttons["openPriceScannerButton"]
        XCTAssertTrue(scanButton.waitForExistence(timeout: 5))
        scanButton.tap()

        let simulateButton = app.buttons["simulateShelfTagButton"]
        XCTAssertTrue(simulateButton.waitForExistence(timeout: 5))
        simulateButton.tap()

        let applyScanButton = app.buttons["applyScannedPriceButton"]
        XCTAssertTrue(applyScanButton.waitForExistence(timeout: 5))
        applyScanButton.tap()

        // Verify live work-hours & 10-year compounded labels populated from scanned tag ($179.99)
        XCTAssertTrue(app.staticTexts["liveWorkHoursLabel"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.descendants(matching: .any)["liveCompoundedLabel"].waitForExistence(timeout: 4))

        let saveButton = app.buttons["savePauseButton"]
        XCTAssertTrue(saveButton.isEnabled)
        saveButton.tap()

        // 4. Verify scanned item ("Portable Bluetooth Speaker") appears in Pause Vault
        XCTAssertTrue(app.staticTexts["Portable Bluetooth Speaker"].waitForExistence(timeout: 5))

        // 5. Test 30-Minute In-Store Walk-Away timer flow
        let walkAwayToolbar = app.buttons["walkAwayToolbarButton"]
        XCTAssertTrue(walkAwayToolbar.waitForExistence(timeout: 4))
        walkAwayToolbar.tap()

        let walkPrice = app.textFields["walkAwayPriceField"]
        XCTAssertTrue(walkPrice.waitForExistence(timeout: 4))
        walkPrice.tap()
        walkPrice.typeText("85")

        let startWalkBtn = app.buttons["startWalkAwayButton"]
        XCTAssertTrue(startWalkBtn.isEnabled)
        startWalkBtn.tap()

        XCTAssertTrue(app.staticTexts["In-Store Temptation"].waitForExistence(timeout: 5))
    }

    @MainActor
    func testPreBuyRealityCheckGoalBucketsAndTabsFlow() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting", "--skip-onboarding", "--seed-sample-data"]
        app.launch()

        // 1. Tap "Bought" on Ready-to-Decide card ("Mechanical Keycap Set") to open 3-Question Reality Check
        let boughtButton = app.buttons["Bought"].firstMatch
        XCTAssertTrue(boughtButton.waitForExistence(timeout: 6))
        boughtButton.tap()

        // 2. Choose "Actually, Skip & Bank..." inside Reality Check sheet!
        let realitySkip = app.buttons["realityCheckSkipButton"]
        XCTAssertTrue(realitySkip.waitForExistence(timeout: 5))
        realitySkip.tap()

        // 3. Navigate to Insights and verify Total Saved ($584 / ₹584) & Goal Buckets section
        app.tabBars.buttons["Insights"].tap()
        let totalSaved = app.staticTexts["insightsTotalSavedLabel"]
        XCTAssertTrue(totalSaved.waitForExistence(timeout: 5))
        XCTAssertTrue(totalSaved.label.contains("584"), "Expected 584 after banking via Reality Check, got: \(totalSaved.label)")
        XCTAssertTrue(app.staticTexts["Savings Goal Buckets"].waitForExistence(timeout: 4))

        // 4. Navigate to History, open Settings, and verify StoreKit 2 Tip Jar sheet
        app.tabBars.buttons["History"].tap()
        XCTAssertTrue(app.staticTexts["Mechanical Keycap Set"].waitForExistence(timeout: 5))
        let settingsBtn = app.buttons["openSettingsButton"]
        XCTAssertTrue(settingsBtn.waitForExistence(timeout: 4))
        settingsBtn.tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 4))

        let tipJarBtn = app.buttons["openTipJarButton"]
        XCTAssertTrue(tipJarBtn.waitForExistence(timeout: 4))
        tipJarBtn.tap()
        XCTAssertTrue(app.buttons["restorePurchasesButton"].waitForExistence(timeout: 5))
    }
}
