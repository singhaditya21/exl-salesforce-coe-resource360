# Impulse Pause — App Store Connect Submission Guide

Everything required by Apple App Review and App Store Connect is pre-configured in this repository:
- **Bundle Identifier:** `com.adityasingh.ImpulsePause` (Widget: `com.adityasingh.ImpulsePause.Widget`)
- **App Group:** `group.com.adityasingh.ImpulsePause`
- **Apple Developer Team ID:** `PBKQ4PD5H3`
- **Version / Build:** `1.0.0` (`1`)
- **Privacy Manifests (`ITMS-91053`):** Included in `ImpulsePause/PrivacyInfo.xcprivacy` and `ImpulsePauseWidget/PrivacyInfo.xcprivacy`
- **Export Compliance:** `ITSAppUsesNonExemptEncryption = false` set in `Config/ImpulsePause-Info.plist`
- **App Icon (`ITMS-90717`):** 1024×1024 24-bit opaque RGB PNG (`hasAlpha: no`)
- **App Store Screenshots:** 6 opaque RGB iPhone screenshots ready in `docs/app-store-screenshots/`

---

## 1. Ready-to-Paste App Store Listing Copy

- **App Name (<= 30 chars):** `Impulse Pause` *(or `Impulse Pause: 72h Spend Rule`)*
- **Subtitle (<= 30 chars):** `Mindful Spending & Save Timer`
- **Primary Category:** `Finance`
- **Secondary Category:** `Productivity` *(or `Lifestyle`)*
- **Age Rating:** `4+` (Answer *No / None* to all objectionable content, gambling, and unrestricted web access questions)

### Promotional Text (<= 170 chars)
```text
Turn sudden shopping urges into intentional choices. See how many hours of work any purchase costs, pause for 72 hours, and watch skipped urges fund your goals—100% offline.
```

### Description
```text
Most budgeting apps only tell you where your money went after you already spent it. Impulse Pause steps in before checkout.

Whenever you feel tempted to buy something non-essential, park it in your Pause Vault in under 10 seconds. Impulse Pause translates the price into hours of your own labor, starts a calm cooling-off timer, and notifies you when the wait is over—so you can either buy mindfully without guilt or skip it and bank the savings.

KEY FEATURES
• Work-Hours Reality Check: Instantly see how many hours of your own after-tax work any item costs as you type its price.
• Smart Cooldown Tiers: Automatically suggests 24 hours for small treats, 72 hours for everyday urges, 7 days for mid-ticket items, or 30 days for major buys—plus custom durations and +48h/+7d snoozes.
• Savings Destination Goal & Streaks: Direct every skipped urge toward a personal goal (like an Emergency Buffer or Trip Fund) and track your consecutive skip streak.
• On-Device Restraint Insights: Explore a 6-month Saved vs. Bought chart and discover which triggers—Late Night, Sale / FOMO, Boredom, Social Ads, or Stress—drive your urges and how often waiting cools them off.
• Home & Lock Screen Widgets: Check your total money saved, reclaimed work hours, and active countdowns at a glance.
• 100% Offline & Private: Zero accounts, zero cloud servers, zero analytics trackers, and zero ads. Export or restore a local JSON backup anytime.
```

### Keywords (<= 100 chars, comma-separated)
```text
impulse buying,72 hour rule,mindful spending,money saver,budget,no spend,savings goal,habit,finance
```

### URLs for App Store Connect
- **Privacy Policy URL:** `https://github.com/singhaditya21/exl-salesforce-coe-resource360/blob/main/PRIVACY_POLICY.md`
- **Support URL:** `https://github.com/singhaditya21/exl-salesforce-coe-resource360/blob/main/SUPPORT.md`

### App Privacy Questionnaire ("Nutrition Label")
- Select **"No, we do not collect data from this app."** (Matches `PrivacyInfo.xcprivacy` where `NSPrivacyCollectedDataTypes` is empty and `NSPrivacyTracking` is `false`.)

### Notes for App Review
```text
Impulse Pause is a 100% offline, self-contained personal finance utility requiring no sign-in or external account.
To test quickly with populated sample data:
1. Complete the Welcome setup screen ("Start Pausing Impulses").
2. Tap "Load Sample Items to Explore" on the empty Pause Vault screen (or tap "+" in the top-right corner to add a new paused item).
3. Tap "Skip & Save" on the Ready-to-Decide item to verify savings banking, Insights charts, and History tracking.
```

---

## 2. Publish to App Store Connect from Xcode

1. Ensure your Apple ID (`Team PBKQ4PD5H3`) has an active **Apple Developer Program** membership and that `com.adityasingh.ImpulsePause` is registered in [App Store Connect](https://appstoreconnect.apple.com).
2. Open the project in Xcode:
   ```bash
   xed .
   ```
3. In Xcode, select **Any iOS Device (arm64)** in the top scheme destination bar.
4. Click **Product → Archive**.
5. When Xcode Organizer opens with the completed archive:
   - Click **Validate App** to run Apple's pre-flight binary checks.
   - Click **Distribute App → App Store Connect → Upload**.
6. In App Store Connect, attach the uploaded build `1.0.0 (1)`, drag in the screenshots from `docs/app-store-screenshots/`, paste the metadata above, and click **Add for Review**.
