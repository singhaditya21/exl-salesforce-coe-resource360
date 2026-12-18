# Privacy Policy — Impulse Pause

**Effective Date:** December 18, 2026  
**Developer:** Aditya Singh

## Summary: Zero Data Collected

**Impulse Pause** is a 100% offline, on-device iOS utility. We do **not** collect, transmit, store, rent, or sell any personal data, usage telemetry, financial data, photos, or device identifiers.

## 1. On-Device Data Storage

All information you enter into Impulse Pause—including item names, prices, notes, optional item photos, hourly wage estimates, currency preferences, and savings goals—is stored exclusively locally on your iPhone using Apple's `SwiftData` and `UserDefaults` frameworks (and shared locally between the Impulse Pause app and its Home/Lock Screen Widget via an on-device iOS App Group container).

- **No Accounts:** Impulse Pause requires no registration, email address, or sign-in.
- **No Network Calls:** Impulse Pause makes zero network requests to developer servers or third-party APIs.
- **No Analytics or Ads:** Impulse Pause includes zero third-party SDKs, trackers, crash reporters, or advertising frameworks.

## 2. Device Permissions

- **Photo Library (`PhotosPicker`):** Accessed only when you explicitly choose to attach a photo to a paused item. Selected photos remain stored strictly on your device.
- **Local Notifications (`UserNotifications`):** If enabled by you, local timers are scheduled purely on-device by iOS to notify you when an item's cooling-off window completes. No push notification servers or device tokens are used.

## 3. Data Export & Deletion

You retain complete control over your data at all times:
- **Export / Restore:** You may export a local `.json` backup file to the destination of your choice using the iOS Share sheet, or restore from a local `.json` file on your device.
- **Deletion:** You can delete individual items, tap **Settings → Erase All Local Items** to wipe all records immediately, or uninstall the app to remove all local app and widget data from your iPhone.

## 4. Contact

If you have questions about this Privacy Policy, please open an issue on the official GitHub repository:  
https://github.com/singhaditya21/exl-salesforce-coe-resource360/issues
