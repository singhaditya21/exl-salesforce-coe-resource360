import SwiftData
import SwiftUI

struct WalkAwayQuickSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let preferences: PausePreferences

    @State private var priceText: String = ""
    @State private var title: String = ""
    @State private var selectedMinutes: Int = 30
    @State private var selectedCategory: ItemCategory = .other
    @State private var showingScanner: Bool = false
    @FocusState private var priceFocused: Bool

    private let minuteOptions: [Int] = [15, 30, 45, 60]

    private var parsedPrice: Decimal {
        let normalized = priceText.replacingOccurrences(of: ",", with: ".")
        guard let val = Decimal(string: normalized), val > 0 else { return 0 }
        return val
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("Standing inside a store right now?", systemImage: "figure.walk.motion")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.teal)

                        Text("Step outside for \(selectedMinutes) minutes before tapping your card. Impulse Pause pins a live countdown to your Dynamic Island & Lock Screen while you walk away.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 2)
                }

                Section("Shelf Price & Optional Name") {
                    HStack(alignment: .center) {
                        Text(currencySymbol(for: preferences.currencyCode))
                            .font(.title.bold())
                            .foregroundStyle(.secondary)

                        TextField("0", text: $priceText)
                            .keyboardType(.decimalPad)
                            .font(.system(size: 32, weight: .bold, design: .rounded).monospacedDigit())
                            .focused($priceFocused)
                            .accessibilityIdentifier("walkAwayPriceField")

                        Spacer()

                        Button {
                            showingScanner = true
                        } label: {
                            Label("Scan Tag", systemImage: "camera.viewfinder")
                                .font(.caption.weight(.semibold))
                        }
                        .buttonStyle(.bordered)
                        .tint(.teal)
                    }

                    if parsedPrice > 0 {
                        HStack(spacing: 8) {
                            Label("Costs \(preferences.formattedWorkHours(for: parsedPrice))", systemImage: "briefcase.fill")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.teal)
                            Spacer()
                            let fv = preferences.compoundedFutureValue(for: parsedPrice)
                            Text("\(preferences.compoundingYears)yr: \(PauseFormatters.currency(fv, currencyCode: preferences.currencyCode))")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }

                    TextField("Item name (defaults to 'In-Store Temptation')", text: $title)
                        .font(.subheadline)
                        .accessibilityIdentifier("walkAwayTitleField")
                }

                Section("Walk-Away Timer") {
                    HStack(spacing: 8) {
                        ForEach(minuteOptions, id: \.self) { mins in
                            let selected = selectedMinutes == mins
                            Button {
                                selectedMinutes = mins
                            } label: {
                                Text("\(mins)m")
                                    .font(.subheadline.weight(.bold).monospacedDigit())
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                                            .fill(selected ? Color.teal : Color(.tertiarySystemGroupedBackground))
                                    )
                                    .foregroundStyle(selected ? .white : .primary)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 2)

                    Picker("Category", selection: $selectedCategory) {
                        ForEach(ItemCategory.allCases) { cat in
                            Label(cat.shortTitle, systemImage: cat.symbolName).tag(cat)
                        }
                    }
                }
            }
            .navigationTitle("Store Walk-Away")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Start \(selectedMinutes)m") {
                        startWalkAway()
                    }
                    .fontWeight(.semibold)
                    .disabled(parsedPrice <= 0)
                    .accessibilityIdentifier("startWalkAwayButton")
                }
            }
            .sheet(isPresented: $showingScanner) {
                PriceScannerSheet(preferences: preferences) { scannedPrice, suggestedTitle in
                    let dbl = NSDecimalNumber(decimal: scannedPrice).doubleValue
                    priceText = dbl == dbl.rounded() ? String(Int(dbl)) : String(format: "%.2f", dbl)
                    if title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, let suggestedTitle {
                        title = suggestedTitle
                    }
                }
            }
            .onAppear {
                priceFocused = true
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func currencySymbol(for code: String) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = code
        return formatter.currencySymbol ?? code
    }

    private func startWalkAway() {
        let now = Date.now
        let cleanedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalTitle = cleanedTitle.isEmpty ? "In-Store Temptation" : cleanedTitle
        let unlockDate = now.addingTimeInterval(TimeInterval(selectedMinutes) * 60.0)

        let item = ImpulseItem(
            title: finalTitle,
            price: parsedPrice,
            category: selectedCategory,
            trigger: .saleFomo,
            createdAt: now,
            durationHours: 1,
            notes: "In-store \(selectedMinutes)-minute walk-away cooldown.",
            customTargetUnlockAt: unlockDate
        )
        modelContext.insert(item)
        try? modelContext.save()

        Task {
            await LocalNotificationScheduler.shared.scheduleUnlockNotification(
                for: item,
                currencyCode: preferences.currencyCode,
                enabled: preferences.notificationsEnabled
            )
            await WalkAwayLiveActivityManager.shared.startWalkAway(
                for: item,
                preferences: preferences
            )
        }
        dismiss()
    }
}
