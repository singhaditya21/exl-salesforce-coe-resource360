# Privacy Policy — Impulse Pause

**Effective Date:** December 18, 2026  
**Developer:** Aditya Singh

## Summary: Zero Data Collected

**Impulse Pause** is a 100% offline, on-device iOS utility. We do **not** collect, transmit, store, rent, or sell any personal data, usage telemetry, financial data, camera feeds, photos, biometric data, or device identifiers.

## 1. On-Device Data Storage

All information you enter into Impulse Pause—including item names, prices, notes, shared product URLs, optional item photos, hourly wage estimates, currency preferences, monthly spending caps, purchase reflections, and savings goal buckets—is stored exclusively locally on your iPhone using Apple's `SwiftData` and `UserDefaults` frameworks (and shared locally between the Impulse Pause app, its Home/Lock Screen Widget, and its iOS Share Sheet Extension via an on-device iOS App Group container).

- **No Accounts:** Impulse Pause requires no registration, email address, or sign-in.
- **No Network Calls:** Impulse Pause makes zero network requests to developer servers or third-party APIs.
- **No Analytics or Ads:** Impulse Pause includes zero third-party SDKs, trackers, crash reporters, or advertising frameworks.

## 2. Device Permissions

- **Camera (`VisionKit` Live Text):** Used strictly on-device when you tap **Scan Tag** to recognize prices on physical store tags. No camera images or recognized text ever leave your iPhone.
- **Photo Library (`PhotosPicker`):** Accessed only when you explicitly choose to attach a photo to a paused item. Selected photos remain stored strictly on your device.
- **Face ID / Passcode (`LocalAuthentication`):** If enabled in Settings, biometric authentication is evaluated purely by the iOS operating system on-device. Impulse Pause never accesses biometric data.
- **Local Notifications & Live Activities (`UserNotifications` / `ActivityKit`):** Local timers and Dynamic Island Walk-Away Live Activities run purely on-device (`pushType: nil`) without push notification servers or device tokens.
- **In-App Purchases (`StoreKit 2`):** Optional tips or Supporter Badge unlocks are processed directly by Apple's App Store using `StoreKit 2`; the developer never receives your payment details.

## 3. Data Export, iCloud Drive & Deletion

You retain complete control over your data at all times:
- **iCloud Drive / Local JSON Backup:** You may manually export a `.json` backup file to your own iCloud Drive or local Files folder, or restore from a `.json` backup file at any time.
- **Deletion:** You can delete individual items, tap **Settings → Erase All Local Items** to wipe all records immediately, or uninstall the app to remove all local app, widget, and extension data from your iPhone.

## 4. Contact

If you have questions about this Privacy Policy, please open an issue on the official GitHub repository:  
https://github.com/singhaditya21/exl-salesforce-coe-resource360/issues
