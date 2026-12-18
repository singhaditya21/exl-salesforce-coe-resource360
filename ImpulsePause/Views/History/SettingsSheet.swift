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
    @AppStorage(PausePreferences.StorageKey.hasCompletedOnboarding) private var hasCompletedOnboarding: Bool = true

    @State private var monthlyPayHelperText: String = ""
    @State private var showMonthlyCalculator: Bool = false
    @State private var showingImporter = false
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
            savingsGoalTitle: savingsGoalTitle,
            savingsGoalAmount: max(0.0, savingsGoalAmount)
        )
    }

    private var backupDocument: ImpulseBackupDocument {
        ImpulseBackupDocument(items: items, preferences: currentPreferences)
    }

    var body: some View {
        NavigationStack {
            Form {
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
                    HStack {
                        Text("Goal Name")
                        Spacer()
                        TextField("Freedom Buffer", text: $savingsGoalTitle)
                            .multilineTextAlignment(.trailing)
                    }

                    HStack {
                        Text("Target Amount")
                        Spacer()
                        TextField("1000", value: $savingsGoalAmount, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .font(.body.monospacedDigit().weight(.semibold))
                            .frame(width: 100)
                    }
                } header: {
                    Text("Savings Destination Goal")
                } footer: {
                    Text("Set to 0 to hide the savings goal progress bar.")
                }

                Section {
                    Toggle("Smart Cooldown Tiers", isOn: $useSmartTiers)

                    Picker("Default Cooldown", selection: $defaultDurationHours) {
                        ForEach(DurationPreset.allCases) { preset in
                            Text("\(preset.shortLabel) (\(preset.subtitle))").tag(preset.hours)
                        }
                    }
                } header: {
                    Text("Cooling-Off Rules")
                } footer: {
                    if useSmartTiers {
                        Text("Smart Tiers auto-suggest 24h under 50, 72h for 50–200, 7d for 200–500, and 30d above 500.")
                    } else {
                        Text("New items will always start with your selected default cooldown.")
                    }
                }

                Section("Privacy & Reminders") {
                    Toggle("Local Unlock Notifications", isOn: $notificationsEnabled)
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
                    ShareLink(
                        item: backupDocument,
                        preview: SharePreview("Impulse Pause JSON Backup")
                    ) {
                        Label("Export Offline JSON Backup (\(items.count) items)", systemImage: "square.and.arrow.up")
                    }

                    Button {
                        showingImporter = true
                    } label: {
                        Label("Restore from JSON Backup", systemImage: "square.and.arrow.down")
                    }

                    Button(role: .destructive) {
                        showingClearConfirmation = true
                    } label: {
                        Label("Erase All Local Items", systemImage: "trash")
                    }
                    .disabled(items.isEmpty)
                } header: {
                    Text("On-Device Data")
                } footer: {
                    Text("Impulse Pause makes zero network connections. All data stays in SwiftData on this device.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        hourlyRate = max(1.0, hourlyRate)
                        savingsGoalAmount = max(0.0, savingsGoalAmount)
                        dismiss()
                    }
                }
            }
            .fileImporter(
                isPresented: $showingImporter,
                allowedContentTypes: [.json],
                allowsMultipleSelection: false
            ) { result in
                handleImport(result: result)
            }
            .alert("Backup Import", isPresented: $showingImportAlert) {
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
                    for item in items {
                        modelContext.delete(item)
                    }
                    try? modelContext.save()
                }
                Button("Cancel", role: .cancel) {}
            }
        }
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
                importResultMessage = "Added \(summary.insertedCount) new item(s) and updated \(summary.updatedCount) existing item(s)."
                showingImportAlert = true
            } catch {
                importResultMessage = "Invalid backup file: \(error.localizedDescription)"
                showingImportAlert = true
            }
        }
    }
}
