import SwiftData
import SwiftUI
import UniformTypeIdentifiers

struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let items: [ImpulseItem]

    @AppStorage(PausePreferences.StorageKey.hourlyRate) private var hourlyRate: Double = 40.0
    @AppStorage(PausePreferences.StorageKey.currencyCode) private var currencyCode: String = PausePreferences.defaultCurrencyCode
    @AppStorage(PausePreferences.StorageKey.defaultDurationHours) private var defaultDurationHours: Int = 72
    @AppStorage(PausePreferences.StorageKey.useSmartTiers) private var useSmartTiers: Bool = true
    @AppStorage(PausePreferences.StorageKey.notificationsEnabled) private var notificationsEnabled: Bool = true
    @AppStorage(PausePreferences.StorageKey.hideAmountsOnLaunch) private var hideAmountsOnLaunch: Bool = false
    @AppStorage(PausePreferences.StorageKey.savingsGoalTitle) private var savingsGoalTitle: String = "Freedom Buffer"
    @AppStorage(PausePreferences.StorageKey.savingsGoalAmount) private var savingsGoalAmount: Double = 1000.0
    @AppStorage(PausePreferences.StorageKey.annualReturnRatePercent) private var annualReturnRatePercent: Double = 8.0
    @AppStorage(PausePreferences.StorageKey.compoundingYears) private var compoundingYears: Int = 10
    @AppStorage(PausePreferences.StorageKey.monthlyDiscretionaryCap) private var monthlyDiscretionaryCap: Double = 400.0
    @AppStorage(PausePreferences.StorageKey.requirePreBuyRealityCheck) private var requirePreBuyRealityCheck: Bool = true
    @AppStorage(PausePreferences.StorageKey.requireBiometricLock) private var requireBiometricLock: Bool = false
    @AppStorage(PausePreferences.StorageKey.goalBucketsJSON) private var goalBucketsJSON: String = ""
    @AppStorage(PausePreferences.StorageKey.hasCompletedOnboarding) private var hasCompletedOnboarding: Bool = true

    @State private var monthlyPayHelperText: String = ""
    @State private var showMonthlyCalculator: Bool = false
    @State private var buckets: [GoalBucket] = []
    @State private var newBucketTitle: String = ""
    @State private var newBucketTargetText: String = ""
    @State private var showingExporter = false
    @State private var showingImporter = false
    @State private var showingTipJar = false
    @State private var importResultMessage: String?
    @State private var showingImportAlert = false
    @State private var showingClearConfirmation = false

    private var currentPreferences: PausePreferences {
        PausePreferences(
            hourlyRate: max(1.0, hourlyRate),
            currencyCode: currencyCode,
            defaultDurationHours: max(1, defaultDurationHours),
            useSmartTiers: useSmartTiers,
            notificationsEnabled: notificationsEnabled,
            hideAmountsOnLaunch: hideAmountsOnLaunch,
            savingsGoalTitle: buckets.first?.title ?? savingsGoalTitle,
            savingsGoalAmount: buckets.first?.targetAmount ?? max(0.0, savingsGoalAmount),
            annualReturnRatePercent: annualReturnRatePercent,
            compoundingYears: compoundingYears,
            monthlyDiscretionaryCap: max(0.0, monthlyDiscretionaryCap),
            requirePreBuyRealityCheck: requirePreBuyRealityCheck,
            requireBiometricLock: requireBiometricLock,
            goalBuckets: buckets.isEmpty ? GoalBucket.defaultBuckets : buckets
        )
    }

    private var backupDocument: ImpulseBackupDocument {
        ImpulseBackupDocument(items: items, preferences: currentPreferences)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Button {
                        showingTipJar = true
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: SupporterStore.shared.hasLifetimeSupporterBadge ? "crown.fill" : "heart.fill")
                                .foregroundStyle(SupporterStore.shared.hasLifetimeSupporterBadge ? .orange : .teal)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(SupporterStore.shared.hasLifetimeSupporterBadge ? "Lifetime Indie Supporter" : "Indie Tip Jar & Supporter Badge")
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                Text("100% of features are free forever · Support ad-free offline software")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .accessibilityIdentifier("openTipJarButton")
                }

                Section {
                    Picker("Currency", selection: $currencyCode) {
                        ForEach(PausePreferences.supportedCurrencies, id: \.self) { code in
                            Text(code).tag(code)
                        }
                    }

                    HStack {
                        Text("After-Tax Hourly Rate")
                        Spacer()
                        TextField("40", value: $hourlyRate, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .font(.body.monospacedDigit().weight(.semibold))
                            .frame(width: 90)
                    }

                    DisclosureGroup("Estimate from Monthly Take-Home Pay", isExpanded: $showMonthlyCalculator) {
                        HStack {
                            TextField("Monthly pay (40h/wk)", text: $monthlyPayHelperText)
                                .keyboardType(.decimalPad)
                            Button("Calculate") {
                                if let monthly = Double(monthlyPayHelperText), monthly > 0 {
                                    hourlyRate = PausePreferences.hourlyRateFromMonthlyTakeHome(monthly)
                                }
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(.teal)
                            .font(.caption.weight(.semibold))
                        }
                    }
                } header: {
                    Text("Work-Hours Calculator")
                } footer: {
                    Text("Used 100% locally on your iPhone to translate prices into hours of your own labor.")
                }

                Section {
                    ForEach(buckets) { bucket in
                        HStack {
                            Image(systemName: bucket.symbolName)
                                .foregroundStyle(.teal)
                            Text(bucket.title)
                                .font(.subheadline.weight(.medium))
                            Spacer()
                            Text(PauseFormatters.currency(Decimal(bucket.targetAmount), currencyCode: currencyCode))
                                .font(.subheadline.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    .onDelete { offsets in
                        buckets.remove(atOffsets: offsets)
                        persistBuckets()
                    }

                    HStack(spacing: 8) {
                        TextField("New goal bucket", text: $newBucketTitle)
                            .font(.subheadline)
                        TextField("Target", text: $newBucketTargetText)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .font(.subheadline.monospacedDigit())
                            .frame(width: 76)
                        Button("Add") {
                            addBucket()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.teal)
                        .font(.caption.weight(.semibold))
                        .disabled(newBucketTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || (Double(newBucketTargetText) ?? 0) <= 0)
                    }
                } header: {
                    Text("Savings Goal Buckets")
                } footer: {
                    Text("Skipped urges fund your goal buckets in priority order.")
                }

                Section {
                    HStack {
                        Text("Monthly Discretionary Cap")
                        Spacer()
                        TextField("400", value: $monthlyDiscretionaryCap, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .font(.body.monospacedDigit().weight(.semibold))
                            .frame(width: 90)
                    }

                    Stepper("Compounding Horizon: \(compoundingYears) yrs", value: $compoundingYears, in: 1...30)

                    Stepper("Expected Return: \(Int(annualReturnRatePercent))% / yr", value: $annualReturnRatePercent, in: 1...20, step: 1)
                } header: {
                    Text("Guardrail & Opportunity Cost")
                } footer: {
                    Text("Set Monthly Discretionary Cap to 0 to hide the monthly spending gauge.")
                }

                Section {
                    Toggle("Smart Cooldown Tiers", isOn: $useSmartTiers)

                    Picker("Default Cooldown", selection: $defaultDurationHours) {
                        ForEach(DurationPreset.allCases) { preset in
                            Text("\(preset.shortLabel) (\(preset.subtitle))").tag(preset.hours)
                        }
                    }

                    Toggle("3-Question Pre-Buy Reality Check", isOn: $requirePreBuyRealityCheck)
                } header: {
                    Text("Cooling-Off & Friction Rules")
                }

                Section("Security, Privacy & Reminders") {
                    Toggle("Face ID / Passcode Vault Lock", isOn: $requireBiometricLock)

                    Toggle("Local Unlock & 30-Day Check-In Alerts", isOn: $notificationsEnabled)
                        .onChange(of: notificationsEnabled) { _, enabled in
                            if !enabled {
                                LocalNotificationScheduler.shared.cancelAllNotifications()
                            }
                        }

                    Toggle("Hide Amounts on Launch", isOn: $hideAmountsOnLaunch)

                    Button {
                        dismiss()
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            hasCompletedOnboarding = false
                        }
                    } label: {
                        Label("Replay Welcome Guide", systemImage: "sparkles")
                    }
                }

                Section {
                    Button {
                        showingExporter = true
                    } label: {
                        Label("Save Backup to iCloud Drive / Files", systemImage: "icloud.and.arrow.up")
                    }

                    ShareLink(
                        item: backupDocument,
                        preview: SharePreview("Impulse Pause JSON Backup")
                    ) {
                        Label("Share JSON Backup (\(items.count) items)", systemImage: "square.and.arrow.up")
                    }

                    Button {
                        showingImporter = true
                    } label: {
                        Label("Restore from iCloud Drive / JSON", systemImage: "icloud.and.arrow.down")
                    }

                    Button(role: .destructive) {
                        showingClearConfirmation = true
                    } label: {
                        Label("Erase All Local Items", systemImage: "trash")
                    }
                    .disabled(items.isEmpty)
                } header: {
                    Text("iCloud Drive & Local Backup")
                } footer: {
                    Text("Impulse Pause runs 100% on-device with zero third-party servers. Save to your iCloud Drive folder in Files to move data seamlessly across devices.")
                }

                Section("About & Privacy") {
                    NavigationLink {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 14) {
                                Label("100% On-Device Privacy Guarantee", systemImage: "lock.shield.fill")
                                    .font(.headline)
                                    .foregroundStyle(.teal)

                                Text("Impulse Pause is engineered to function completely offline. It contains no user accounts, no cloud servers, no advertising SDKs, and no analytics trackers.")
                                    .font(.subheadline)

                                Text("• Data Storage: Your paused items, notes, optional photos, hourly rate, and goal buckets are stored solely on your iPhone using Apple SwiftData and UserDefaults (shared locally with the Widget and Share Sheet extension via an on-device App Group).")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)

                                Text("• Permissions: Camera access is used only on-device for Live Text price-tag scanning. Photo library access is used only when attaching a photo. Face ID / Passcode is evaluated locally by iOS LocalAuthentication. Local notifications alert you when timers finish or for 30-day post-purchase check-ins.")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)

                                Text("• Deletion & Control: Export or restore JSON backups via iCloud Drive / Files, or erase all local records anytime.")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            .padding(20)
                        }
                        .navigationTitle("Privacy Policy")
                        .navigationBarTitleDisplayMode(.inline)
                    } label: {
                        Label("Privacy Policy (Zero Data Collected)", systemImage: "hand.raised.fill")
                    }

                    HStack {
                        Text("Version")
                        Spacer()
                        Text("\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.1.0") (\(Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"))")
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        hourlyRate = max(1.0, hourlyRate)
                        monthlyDiscretionaryCap = max(0.0, monthlyDiscretionaryCap)
                        persistBuckets()
                        dismiss()
                    }
                }
            }
            .onAppear {
                buckets = goalBucketsJSON.isEmpty
                    ? PausePreferences.decodeBuckets("", fallbackTitle: savingsGoalTitle, fallbackAmount: savingsGoalAmount)
                    : PausePreferences.decodeBuckets(goalBucketsJSON, fallbackTitle: savingsGoalTitle, fallbackAmount: savingsGoalAmount)
            }
            .sheet(isPresented: $showingTipJar) {
                SupporterTipJarSheet()
            }
            .fileExporter(
                isPresented: $showingExporter,
                document: ImpulseBackupFileDocument(document: backupDocument),
                contentType: .json,
                defaultFilename: "ImpulsePause-Backup"
            ) { result in
                switch result {
                case .success:
                    importResultMessage = "Backup saved cleanly to Files / iCloud Drive."
                    showingImportAlert = true
                case let .failure(error):
                    importResultMessage = "Could not save backup: \(error.localizedDescription)"
                    showingImportAlert = true
                }
            }
            .fileImporter(
                isPresented: $showingImporter,
                allowedContentTypes: [.json],
                allowsMultipleSelection: false
            ) { result in
                handleImport(result: result)
            }
            .alert("Backup & Sync", isPresented: $showingImportAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(importResultMessage ?? "")
            }
            .confirmationDialog(
                "Erase all \(items.count) items from this iPhone?",
                isPresented: $showingClearConfirmation,
                titleVisibility: .visible
            ) {
                Button("Erase Everything", role: .destructive) {
                    LocalNotificationScheduler.shared.cancelAllNotifications()
                    Task {
                        await WalkAwayLiveActivityManager.shared.endAllWalkAways()
                    }
                    for item in items {
                        modelContext.delete(item)
                    }
                    try? modelContext.save()
                }
                Button("Cancel", role: .cancel) {}
            }
        }
    }

    private func addBucket() {
        let trimmed = newBucketTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let target = Double(newBucketTargetText), target > 0 else { return }
        buckets.append(GoalBucket(title: trimmed, targetAmount: target))
        newBucketTitle = ""
        newBucketTargetText = ""
        persistBuckets()
    }

    private func persistBuckets() {
        if let first = buckets.first {
            savingsGoalTitle = first.title
            savingsGoalAmount = first.targetAmount
        }
        goalBucketsJSON = PausePreferences.encodeBuckets(buckets)
    }

    private func handleImport(result: Result<[URL], Error>) {
        switch result {
        case .failure(let error):
            importResultMessage = "Could not open file: \(error.localizedDescription)"
            showingImportAlert = true
        case .success(let urls):
            guard let url = urls.first else { return }
            let didAccess = url.startAccessingSecurityScopedResource()
            defer {
                if didAccess {
                    url.stopAccessingSecurityScopedResource()
                }
            }
            do {
                let data = try Data(contentsOf: url)
                let summary = try ImpulseBackupDocument.restore(from: data, into: modelContext)
                buckets = PausePreferences.load().goalBuckets
                importResultMessage = "Added \(summary.insertedCount) new item(s) and updated \(summary.updatedCount) existing item(s)."
                showingImportAlert = true
            } catch {
                importResultMessage = "Invalid backup file: \(error.localizedDescription)"
                showingImportAlert = true
            }
        }
    }
}
