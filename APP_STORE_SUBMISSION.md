# Impulse Pause — App Store Connect Submission Guide (`v1.2.0`)

Everything required by Apple App Review and App Store Connect is pre-configured in this repository:
- **Bundle Identifiers:**
  - App: `com.adityasingh.ImpulsePause`
  - Widget Extension: `com.adityasingh.ImpulsePause.Widget`
  - Share Sheet Extension: `com.adityasingh.ImpulsePause.Share`
- **App Group:** `group.com.adityasingh.ImpulsePause`
- **Apple Developer Team ID:** `PBKQ4PD5H3`
- **Version / Build:** `1.2.0` (`1`)
- **Live Activities:** `NSSupportsLiveActivities = true` enabled with Dynamic Island & Lock Screen `ActivityConfiguration`
- **StoreKit 2 (Optional IAPs):** Configured in `Config/ImpulsePause.storekit` (`com.adityasingh.ImpulsePause.tip.coffee`, `com.adityasingh.ImpulsePause.tip.boost`, `com.adityasingh.ImpulsePause.supporter.lifetime`) — 100% of app features work without requiring IAP setup first
- **Privacy Manifests (`ITMS-91053`):** Included in `ImpulsePause/`, `ImpulsePauseWidget/`, and `ImpulsePauseShare/`
- **Export Compliance:** `ITSAppUsesNonExemptEncryption = false` set in `Config/ImpulsePause-Info.plist`
- **App Icon (`ITMS-90717`):** 1024×1024 24-bit opaque RGB PNG (`hasAlpha: no`)
- **App Store Screenshots:** Opaque RGB `1206×2622` iPhone screenshots ready in `docs/app-store-screenshots/`

---

## 1. Ready-to-Paste App Store Listing Copy

- **App Name (<= 30 chars):** `Impulse Pause`
- **Subtitle (<= 30 chars):** `Mindful Spending & Save Timer`
- **Primary Category:** `Finance`
- **Secondary Category:** `Productivity`
- **Age Rating:** `4+`

### Promotional Text (<= 170 chars)
```text
Pause shopping urges in 1 tap from Safari or scan store tags live. See work-hours & 10-year compounded cost, wait 72 hours, and fund your real goals—100% offline.
```

### Description
```text
Most budgeting apps only tell you where your money went after you already spent it. Impulse Pause steps in before checkout.

Whenever you feel tempted to buy something non-essential, park it in your Pause Vault in seconds—from the app, via the iOS Share Sheet in Safari, or by scanning a store price tag with your camera. Impulse Pause translates every price into hours of your own labor and 10-year compounded value, starts a calm cooling-off timer, and notifies you when the wait is over.

KEY FEATURES
• Work-Hours & 10-Year Compounding Check: Instantly see both hours of after-tax labor and 10-year compounded growth for any price.
• iOS Share Sheet Extension: Pause products in one tap straight from Safari or your favorite shopping apps.
• In-Store Price Tag Scanner: Point your camera at a physical price tag for live on-device OCR labor-cost calculation.
• 3-Question Pre-Buy Reality Check & Monthly Spend Cap: Gentle pre-purchase check-in questions plus an optional monthly discretionary guardrail.
• 30-Day "Worth It or Regret It?" Score: Follow-up check-ins on items you do buy reveal which categories and triggers genuinely bring lasting value.
• Multi-Goal Savings Buckets & Streaks: Watch skipped urges fund your priority goals (Emergency Buffer, Trip Fund, Dream Upgrade) and build skip streaks.
• 30-Minute In-Store Walk-Away (Dynamic Island & Live Activity): Standing inside a store? Start a 30-minute walk-out countdown pinned live to your Dynamic Island and Lock Screen before tapping your card.
• Interactive Widgets & Siri Shortcuts: Tap Skip & Save or +48h right from your Home Screen widget, or ask Siri to pause an impulse or check your savings.
• Face ID Lock & iCloud Drive Backup: Optional biometric vault lock and one-tap JSON backup/restore via iCloud Drive or Files—100% offline with zero accounts, ads, or trackers.
```

### Keywords (<= 100 chars)
```text
impulse buying,72 hour rule,mindful spending,money saver,budget,no spend,savings goal,price scanner
```

### URLs for App Store Connect
- **Privacy Policy URL:** `https://github.com/singhaditya21/exl-salesforce-coe-resource360/blob/main/PRIVACY_POLICY.md`
- **Support URL:** `https://github.com/singhaditya21/exl-salesforce-coe-resource360/blob/main/SUPPORT.md`

### App Privacy Questionnaire ("Nutrition Label")
- Select **"No, we do not collect data from this app."**

### Notes for App Review
```text
Impulse Pause is a 100% offline personal finance utility requiring no login or external account.
To explore quickly:
1. Tap "Start Pausing Impulses" on the Welcome setup sheet.
2. Tap "Load Sample Items to Explore" on the Pause Vault screen (or tap "+" -> "Scan Tag" to test price scanning).
3. Tap "Bought" on the Ready-to-Decide item to preview the 3-Question Pre-Buy Reality Check, or tap "Skip & Save" to bank savings across Goal Buckets in Insights.
4. You can also share any webpage from Safari -> Share -> Impulse Pause to test the Share Extension.
```
