# Impulse Pause — Support & FAQ

Need help with **Impulse Pause** for iPhone? Find answers to common questions below or reach out via GitHub Issues.

---

## Frequently Asked Questions

### How does the cooling-off timer work offline?
When you pause an item, Impulse Pause records the target unlock timestamp locally on your iPhone and schedules an on-device iOS notification. Even in Airplane Mode with zero internet access, your timers and unlock reminders work normally.

### How is "Hours of Work" calculated?
Impulse Pause divides the item's price by the **After-Tax Hourly Rate** configured in **History → Settings (gear icon)**. You can type an hourly rate directly or expand **Estimate from Monthly Take-Home Pay** (based on a standard 40-hour work week).

### What are Smart Cooldown Tiers?
When **Smart Cooldown Tiers** is turned on, Impulse Pause automatically pre-selects a pause length proportional to the item's price:
- **Under 50:** 24 Hours (*Quick treat*)
- **50 – 200:** 72 Hours (*Classic rule*)
- **200 – 500:** 7 Days (*Mid-ticket*)
- **Above 500:** 30 Days (*Major buy*)

You can override the duration on any item using the quick pills (`24h`, `72h`, `7d`, `30d`) or the **Custom Duration** stepper.

### How do I back up or transfer my data to a new iPhone?
Open **History → Settings → Export Offline JSON Backup** and save the `.json` file to Files or AirDrop it to your new iPhone. On the new device, open **History → Settings → Restore from JSON Backup** and select the file.

### Why didn't I receive an unlock notification?
Check both:
1. **History → Settings → Local Unlock Notifications** is toggled on inside Impulse Pause.
2. **iOS Settings → Notifications → Impulse Pause → Allow Notifications** is enabled on your iPhone.

---

## Contact & Bug Reports

For bug reports, feature requests, or support inquiries, please open an issue at:  
https://github.com/singhaditya21/exl-salesforce-coe-resource360/issues
