# Impulse Pause

**Impulse Pause** (`v1.2.0`) is a 100% offline, zero-dependency iPhone application built with **SwiftUI**, **SwiftData**, **SwiftCharts**, **WidgetKit**, **ActivityKit**, **StoreKit 2**, **AppIntents**, **VisionKit**, **LocalAuthentication**, and a native **iOS Share Sheet Extension**. Instead of tracking money after you spend it, Impulse Pause inserts an intentional cooling-off window between an impulse urge and checkout—translating every price into hours of your own work and 10-year compounded growth, while turning skipped urges into visible savings across your goals.

## Key Capabilities

- **100% On-Device & Private:** Zero accounts, servers, analytics SDKs, or third-party data feeds. All data stays locally in `SwiftData`, `UserDefaults`, and an on-device App Group (`group.com.adityasingh.ImpulsePause`).
- **Work-Hours & 10-Year Compounding Reality Check:** Instantly see both hours of labor and 10-year compounded investment value (`P × (1 + r)^n`) as you type or scan any price.
- **In-Store Price Tag Scanner (`VisionKit` Live Text):** Point your camera at a physical store shelf tag for real-time offline OCR price extraction and labor-cost overlay.
- **iOS Share Sheet Extension (`ImpulsePauseShareExtension`):** Share products directly from Safari or any shopping app into your Pause Vault in one tap.
- **3-Question Pre-Buy Reality Check & Monthly Spend Guardrail:** Gentle pre-purchase check-in questions plus an optional monthly discretionary spending gauge.
- **30-Day "Worth It or Regret It?" Check-In:** Automatic 30-day local follow-up reminders on items you do buy, building a personal **Post-Purchase Worth-It Score** in Insights.
- **Multi-Goal Savings Buckets & Skip Streaks:** Waterfall skipped urges across custom priority goal buckets (*Freedom Buffer*, *Trip Fund*, *Dream Upgrade*) and track consecutive skip streaks.
- **30-Minute In-Store Walk-Away (`ActivityKit` Dynamic Island & Live Activity):** Standing inside a store? Start a 15–60 minute Walk-Away timer pinned live to your Dynamic Island and Lock Screen while you step outside before deciding.
- **Interactive Widgets & Siri Shortcuts (`WidgetKit` + `AppIntents`):** Tap **Skip & Save** or **+48h** directly on the Home Screen widget, or use Siri / Action Button (*"Pause an impulse in Impulse Pause"*, *"Check my savings in Impulse Pause"*).
- **Smart 5-Star Rating Prompt & Serverless `StoreKit 2` Tip Jar:** Milestone-gated, 90-day-throttled `requestReview` prompts after skipped urges, plus an optional serverless `StoreKit 2` Indie Tip Jar & Lifetime Supporter Badge (all features remain 100% free).
- **Face ID / Passcode Vault Lock & iCloud Drive Backup:** Optional `LocalAuthentication` biometric lock plus one-tap export/restore to iCloud Drive or local Files.

## Project Structure

- `ImpulsePause/` — Main SwiftUI app (`App`, `Models`, `Services`, `Views`, `Assets.xcassets`, `PrivacyInfo.xcprivacy`)
- `ImpulsePauseWidget/` — Interactive `WidgetKit` Home Screen & Lock Screen extension
- `ImpulsePauseShare/` — Native iOS Share Sheet extension (`ImpulsePauseShareExtension`)
- `ImpulsePauseTests/` — Domain, OCR parser, compounding, multi-goal, backup v2, and shared-inbox unit tests
- `ImpulsePauseUITests/` — End-to-end `XCUITest` UI automation suite
- `Config/` — App Group entitlements, `Info.plist` files, and App Store Connect `ExportOptions`
- `docs/app-store-screenshots/` — Opaque `1206×2622` App Store Connect iPhone screenshots
- [PRIVACY_POLICY.md](PRIVACY_POLICY.md), [SUPPORT.md](SUPPORT.md), and [APP_STORE_SUBMISSION.md](APP_STORE_SUBMISSION.md) — Public App Store Connect policy/support pages and submission metadata kit

## Build & Test

Open `ImpulsePause.xcodeproj` in Xcode (Xcode 16+ / Swift 6, iOS 17.0+) and press **⌘R**, or run the full unit + UI test suite from Terminal:

```bash
xcodebuild -project ImpulsePause.xcodeproj \
  -scheme ImpulsePause \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -parallel-testing-enabled NO \
  test
```
