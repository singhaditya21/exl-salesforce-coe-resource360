# Impulse Pause

**Impulse Pause** is a 100% offline, zero-dependency iPhone application built with **SwiftUI**, **SwiftData**, **SwiftCharts**, and **WidgetKit**. Instead of tracking money after you spend it, Impulse Pause inserts an intentional cooling-off window between an impulse urge and checkout—translating every price into hours of your own work and turning skipped urges into visible, compounding savings.

## Features

- **100% On-Device & Private:** Zero accounts, servers, analytics SDKs, or third-party data feeds. All data stays locally in `SwiftData`, `UserDefaults`, and an App Group snapshot for widgets.
- **Work-Hours Reality Check:** Converts any price into hours of labor in real time (with a built-in monthly take-home pay calculator).
- **Smart Cooldown Tiers & Custom Durations:** Automatically suggests `24h` (`< 50`), `72h` (`50–200`), `7d` (`200–500`), or `30d` (`> 500`), plus custom hour/day overrides and `+48h` / `+7d` snoozes.
- **Savings Destination Goal & Skip Streaks:** Track consecutive skipped impulses and watch banked restraint fund a personal goal (*e.g., Freedom Buffer*).
- **Restraint Insights (`SwiftCharts`):** 6-month Saved vs. Bought bar chart alongside skip-rate breakdowns by emotional/situational trigger (*Sale / FOMO*, *Late Night*, *Boredom*, *Stress Relief*, *Social / Ad*, *Practical Upgrade*) and category.
- **Home Screen & Lock Screen Widgets (`WidgetKit`):** Small, Medium, Circular, and Rectangular widgets showing total savings, goal progress, and live countdown timers with deep links (`impulsepause://vault`, `impulsepause://new`).
- **Full Offline Data Portability:** Export and idempotently restore complete `.json` backups via `ShareLink` and `.fileImporter`, plus local unlock reminders via `UNUserNotificationCenter`.

## Project Structure

- `ImpulsePause/` — Main SwiftUI app (`App`, `Models`, `Services`, `Views`, `Assets.xcassets`)
- `ImpulsePauseWidget/` — `WidgetKit` Home Screen & Lock Screen extension
- `ImpulsePauseTests/` — Domain, persistence, backup-restore, and widget-sync unit tests
- `ImpulsePauseUITests/` — End-to-end `XCUITest` UI automation suite
- `Config/` — App Group entitlements, URL scheme & Export Compliance `Info.plist`, Widget extension `Info.plist`, and `ExportOptions-AppStore.plist`
- `docs/app-store-screenshots/` — Opaque `1206×2622` App Store Connect iPhone screenshots
- [PRIVACY_POLICY.md](PRIVACY_POLICY.md), [SUPPORT.md](SUPPORT.md), and [APP_STORE_SUBMISSION.md](APP_STORE_SUBMISSION.md) — Public App Store Connect policy/support pages and submission metadata kit

## Build & Run

Open `ImpulsePause.xcodeproj` in Xcode (Xcode 16+ / Swift 6, iOS 17.0+) and press **⌘R**, or run the full unit + UI test suite from Terminal:

```bash
xcodebuild -project ImpulsePause.xcodeproj \
  -scheme ImpulsePause \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -parallel-testing-enabled NO \
  test
```
